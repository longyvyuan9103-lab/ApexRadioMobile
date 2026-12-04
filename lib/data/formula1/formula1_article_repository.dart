import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:html/parser.dart' as html_parser;

import '../../domain/news_article.dart';
import '../../domain/news_article_content.dart';
import '../news_article_repository.dart';
import '../news_repository.dart';

class Formula1ArticleRepository implements NewsArticleRepository {
  Formula1ArticleRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final HttpClient _client;

  @override
  Future<NewsArticleContent> fetchArticle(NewsArticle article) async {
    final uri = article.url;
    if (!uri.isScheme('https') ||
        !(uri.host == 'formula1.com' || uri.host.endsWith('.formula1.com'))) {
      throw const NewsDataException('当前全文解析器只支持 Formula 1 官方文章。');
    }
    try {
      final request = await _client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw NewsDataException('新闻正文返回错误（HTTP ${response.statusCode}）。');
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 5 * 1024 * 1024) {
        throw const NewsDataException('新闻正文超过允许的大小。');
      }
      return parseArticle(utf8.decode(bytes.takeBytes()), article);
    } on NewsDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw NewsDataException('新闻正文连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw NewsDataException('无法连接新闻正文，请检查网络。', error);
    } on FormatException catch (error) {
      throw NewsDataException('新闻正文格式无法识别。', error);
    } on HttpException catch (error) {
      throw NewsDataException('新闻正文服务暂时不可用。', error);
    }
  }

  static NewsArticleContent parseArticle(String source, NewsArticle article) {
    final document = html_parser.parse(source);
    Map<String, dynamic>? metadata;
    for (final script in document.querySelectorAll(
      'script[type="application/ld+json"]',
    )) {
      try {
        final decoded = jsonDecode(script.text);
        metadata = _findNewsArticle(decoded);
        if (metadata != null) break;
      } on FormatException {
        // A malformed unrelated JSON-LD block must not hide later valid blocks.
      }
    }
    final paragraphs = <String>[];
    for (final element in document.querySelectorAll('p')) {
      final classes = element.attributes['class'] ?? '';
      if (!classes.contains('typography-module_body')) continue;
      final text = element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.isEmpty || _isBoilerplate(text)) continue;
      if (!paragraphs.contains(text)) paragraphs.add(text);
    }
    if (paragraphs.isEmpty) {
      throw const NewsDataException('官方页面未返回可识别的正文，请打开原文阅读。');
    }
    final published = DateTime.tryParse(
      metadata?['datePublished']?.toString() ?? '',
    );
    final publisher = metadata?['publisher'];
    final publisherName = publisher is Map<String, dynamic>
        ? publisher['name']?.toString()
        : null;
    final image =
        _imageUrl(metadata?['image']) ?? _metaContent(document, 'og:image');
    return NewsArticleContent(
      title: metadata?['headline']?.toString().trim().isNotEmpty == true
          ? metadata!['headline'].toString().trim()
          : article.title,
      paragraphs: List.unmodifiable(paragraphs),
      source: publisherName?.isNotEmpty == true
          ? publisherName!
          : article.source,
      publishedAt: published ?? article.publishedAt,
      imageUrl: _validImageUri(image ?? article.imageUrl?.toString()),
    );
  }

  static Uri? _validImageUri(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
        ? uri
        : null;
  }

  static Map<String, dynamic>? _findNewsArticle(Object? value) {
    if (value is List<dynamic>) {
      for (final item in value) {
        final found = _findNewsArticle(item);
        if (found != null) return found;
      }
    } else if (value is Map<String, dynamic>) {
      final type = value['@type'];
      if (type == 'NewsArticle' ||
          (type is List<dynamic> && type.contains('NewsArticle'))) {
        return value;
      }
      for (final item in value.values) {
        final found = _findNewsArticle(item);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String? _imageUrl(Object? value) {
    if (value is String) return value;
    if (value is Map<String, dynamic>) return value['url']?.toString();
    if (value is List<dynamic> && value.isNotEmpty) {
      return _imageUrl(value.first);
    }
    return null;
  }

  static String? _metaContent(dynamic document, String property) {
    return document
        .querySelector('meta[property="$property"]')
        ?.attributes['content'];
  }

  static bool _isBoilerplate(String text) {
    final normalized = text.toLowerCase();
    const navigationLabels = {
      'authentics',
      'store',
      'tickets',
      'hospitality',
      'experiences',
      'arcade',
    };
    return navigationLabels.contains(normalized) ||
        normalized.contains('download the official formula 1 app') ||
        normalized.contains('© 2003-') ||
        normalized.startsWith('f1 store') ||
        normalized.startsWith('follow formula 1');
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}
