import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import '../../domain/news_article.dart';
import '../news_repository.dart';

class AutosportNewsRepository extends NewsRepository {
  AutosportNewsRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static final _feedUri = Uri.parse('https://www.autosport.com/rss/f1/news/');
  final HttpClient _client;

  @override
  Future<List<NewsArticle>> fetchLatestNews() async {
    try {
      final request = await _client.getUrl(_feedUri);
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/rss+xml, application/xml, text/xml',
      );
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw NewsDataException('新闻服务返回错误（HTTP ${response.statusCode}）。');
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 3 * 1024 * 1024) {
        throw const NewsDataException('新闻数据超过允许的大小。');
      }
      return parseAutosportFeed(utf8.decode(bytes.takeBytes()));
    } on NewsDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw NewsDataException('新闻服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw NewsDataException('无法连接新闻服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw NewsDataException('新闻服务返回了无效内容。', error);
    } on HttpException catch (error) {
      throw NewsDataException('新闻服务暂时不可用。', error);
    }
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}

List<NewsArticle> parseAutosportFeed(
  String source, {
  String sourceName = 'Autosport',
}) {
  try {
    final document = XmlDocument.parse(source);
    final articles = <NewsArticle>[];
    for (final item in document.findAllElements('item').take(50)) {
      final title = _plainText(_childText(item, 'title'));
      final link = Uri.tryParse(_childText(item, 'link'));
      if (title.isEmpty ||
          link == null ||
          !link.isScheme('https') ||
          link.host.isEmpty) {
        continue;
      }
      final enclosure = item.findElements('enclosure').firstOrNull;
      final imageUrl = Uri.tryParse(enclosure?.getAttribute('url') ?? '');
      final publishedText = _childText(item, 'pubDate');
      articles.add(
        NewsArticle(
          id: _childText(item, 'guid').isEmpty
              ? link.toString()
              : _childText(item, 'guid'),
          title: title,
          summary: _plainText(_childText(item, 'description')),
          url: link,
          publishedAt: _parsePublishedAt(publishedText),
          source: sourceName,
          imageUrl: imageUrl != null && imageUrl.isScheme('https')
              ? imageUrl
              : null,
        ),
      );
    }
    return List.unmodifiable(articles);
  } on FormatException {
    rethrow;
  } on Object catch (error) {
    throw NewsDataException('新闻内容格式无法识别。', error);
  }
}

String _childText(XmlElement item, String name) {
  return item.findElements(name).firstOrNull?.innerText.trim() ?? '';
}

String _plainText(String html) {
  final text = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return text
      .replaceFirst(RegExp(r'Read more\.?$|Keep reading\.?$'), '')
      .trim();
}

DateTime? _parsePublishedAt(String value) {
  if (value.isEmpty) return null;
  try {
    final normalized = value.replaceFirst(RegExp(r' [+-]0000$'), ' GMT');
    return HttpDate.parse(normalized);
  } on FormatException {
    return null;
  }
}
