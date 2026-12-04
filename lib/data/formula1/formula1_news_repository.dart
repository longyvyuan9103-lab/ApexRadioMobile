import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:html/parser.dart' as html_parser;

import '../../domain/news_article.dart';
import '../news_repository.dart';

/// Formula 1's public listing exposes real page cursors and structured article
/// metadata. Only fields returned by the publisher are mapped to the domain.
class Formula1NewsRepository implements NewsRepository {
  Formula1NewsRepository({HttpClient? client, this.publishedAtLoader})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final HttpClient _client;
  final Future<DateTime?> Function(Uri url)? publishedAtLoader;
  final Map<String, DateTime> _publishedAtCache = {};

  @override
  Future<List<NewsArticle>> fetchLatestNews() async {
    return (await fetchNewsPage(1)).articles;
  }

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    if (page < 1) throw const NewsDataException('新闻页码无效。');
    final uri = Uri.https(
      'www.formula1.com',
      '/en/latest',
      page == 1 ? null : {'page': '$page'},
    );
    try {
      final request = await _client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw NewsDataException('官方新闻服务返回错误（HTTP ${response.statusCode}）。');
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 5 * 1024 * 1024) {
        throw const NewsDataException('新闻数据超过允许的大小。');
      }
      final feedPage = parseNewsListingPage(
        utf8.decode(bytes.takeBytes()),
        currentPage: page,
      );
      return NewsFeedPage(
        articles: await enrichPublishedAt(
          feedPage.articles,
          loader: publishedAtLoader ?? _fetchPublishedAt,
        ),
        nextPage: feedPage.nextPage,
      );
    } on NewsDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw NewsDataException('官方新闻服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw NewsDataException('无法连接官方新闻服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw NewsDataException('官方新闻服务返回了无效内容。', error);
    } on HttpException catch (error) {
      throw NewsDataException('官方新闻服务暂时不可用。', error);
    }
  }

  static NewsFeedPage parseNewsListingPage(
    String source, {
    int currentPage = 1,
  }) {
    final document = html_parser.parse(source);
    final articles = <NewsArticle>[];
    final seen = <String>{};
    for (final script in document.querySelectorAll('script')) {
      final text = script.text;
      const prefix = 'self.__next_f.push(';
      if (!text.startsWith(prefix) || !text.endsWith(')')) continue;
      try {
        final payload = jsonDecode(
          text.substring(prefix.length, text.length - 1),
        );
        if (payload is! List<dynamic> ||
            payload.length < 2 ||
            payload[1] is! String) {
          continue;
        }
        for (final items in _itemArrays(payload[1] as String)) {
          for (final value in items) {
            if (value is! Map<String, dynamic>) continue;
            final article = _articleFromMetadata(value);
            if (article != null && seen.add(article.id)) articles.add(article);
          }
        }
      } on FormatException {
        // Unrelated or incomplete streaming scripts do not invalidate the page.
      }
    }
    final nextHref = document
        .querySelector('link[rel="next"]')
        ?.attributes['href'];
    final nextUri = nextHref == null ? null : Uri.tryParse(nextHref);
    final parsedNext = int.tryParse(nextUri?.queryParameters['page'] ?? '');
    final nextPage = parsedNext != null && parsedNext > currentPage
        ? parsedNext
        : null;
    return NewsFeedPage(
      articles: List.unmodifiable(articles),
      nextPage: articles.isEmpty ? null : nextPage,
    );
  }

  static Future<List<NewsArticle>> enrichPublishedAt(
    List<NewsArticle> articles, {
    required Future<DateTime?> Function(Uri url) loader,
    int concurrency = 4,
  }) async {
    if (articles.isEmpty) return const [];
    final result = List<NewsArticle>.of(articles);
    var nextIndex = 0;

    Future<void> worker() async {
      while (nextIndex < result.length) {
        final index = nextIndex++;
        final article = result[index];
        if (article.publishedAt != null) continue;
        final publishedAt = await loader(article.url);
        if (publishedAt != null) {
          result[index] = article.copyWith(publishedAt: publishedAt);
        }
      }
    }

    final workerCount = concurrency.clamp(1, result.length);
    await Future.wait([
      for (var index = 0; index < workerCount; index++) worker(),
    ]);
    return List.unmodifiable(result);
  }

  Future<DateTime?> _fetchPublishedAt(Uri url) async {
    if (!url.isScheme('https') ||
        !(url.host == 'formula1.com' || url.host.endsWith('.formula1.com'))) {
      return null;
    }
    final cacheKey = url.toString();
    final cached = _publishedAtCache[cacheKey];
    if (cached != null) return cached;
    try {
      final request = await _client.getUrl(url);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 5 * 1024 * 1024) return null;
      final publishedAt = parseArticlePublishedAt(
        utf8.decode(bytes.takeBytes()),
      );
      if (publishedAt != null) _publishedAtCache[cacheKey] = publishedAt;
      return publishedAt;
    } on Object {
      return null;
    }
  }

  static DateTime? parseArticlePublishedAt(String source) {
    final match = RegExp(r'"datePublished"\s*:\s*"([^"]+)"').firstMatch(source);
    final value = match?.group(1);
    return value == null ? null : DateTime.tryParse(value);
  }

  static Iterable<List<dynamic>> _itemArrays(String source) sync* {
    const marker = '"items":';
    var offset = 0;
    while (offset < source.length) {
      final found = source.indexOf(marker, offset);
      if (found < 0) break;
      final start = found + marker.length;
      final json = _jsonArrayAt(source, start);
      if (json == null) {
        offset = start;
        continue;
      }
      offset = start + json.length;
      final decoded = jsonDecode(json);
      if (decoded is List<dynamic> &&
          decoded.any(
            (value) => value is Map<String, dynamic> && value['slug'] is String,
          )) {
        yield decoded;
      }
    }
  }

  static String? _jsonArrayAt(String source, int start) {
    if (start >= source.length || source[start] != '[') return null;
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var index = start; index < source.length; index++) {
      final char = source[index];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (char == r'\') {
          escaped = true;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }
      if (char == '"') {
        inString = true;
      } else if (char == '[') {
        depth++;
      } else if (char == ']') {
        depth--;
        if (depth == 0) return source.substring(start, index + 1);
      }
    }
    return null;
  }

  static NewsArticle? _articleFromMetadata(Map<String, dynamic> metadata) {
    final id = metadata['id']?.toString().trim() ?? '';
    final slug = metadata['slug']?.toString().trim() ?? '';
    final title = _plainText(metadata['title']?.toString() ?? '');
    if (id.isEmpty || slug.isEmpty || title.isEmpty) return null;
    final thumbnail = metadata['thumbnail'];
    final image = thumbnail is Map<String, dynamic> ? thumbnail['image'] : null;
    final rawImageUrl = image is Map<String, dynamic>
        ? image['url']?.toString() ?? ''
        : '';
    final thumbnailUrl = rawImageUrl.replaceFirst(
      '/image/upload/',
      '/image/upload/c_fill,w_960/',
    );
    final imageUrl = Uri.tryParse(thumbnailUrl);
    return NewsArticle(
      id: id,
      title: title,
      summary: _plainText(metadata['metaDescription']?.toString() ?? ''),
      url: Uri.https('www.formula1.com', '/en/latest/article/$slug.$id'),
      publishedAt: DateTime.tryParse(metadata['publishedAt']?.toString() ?? ''),
      source: 'Formula 1',
      imageUrl: imageUrl != null && imageUrl.isScheme('https')
          ? imageUrl
          : null,
    );
  }

  static String _plainText(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  void dispose() {
    _client.close(force: true);
  }
}
