import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'f1_media_catalog.dart';

class TeamEditorialRepository {
  TeamEditorialRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final HttpClient _client;
  final _cache = <String, List<String>>{};
  final _pending = <String, Future<List<String>>>{};

  Future<List<String>> fetchGallery(
    String constructorId, {
    bool forceRefresh = false,
  }) {
    final cached = _cache[constructorId];
    if (!forceRefresh && cached != null) return Future.value(cached);
    return _pending.putIfAbsent(constructorId, () async {
      try {
        final profile = F1MediaCatalog.teamProfile(constructorId);
        if (profile == null) return const <String>[];
        final request = await _client.getUrl(Uri.parse(profile));
        request.headers.set(HttpHeaders.acceptHeader, 'text/html');
        final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>();
          throw HttpException('Team profile returned ${response.statusCode}');
        }
        final bytes = await response
            .timeout(const Duration(seconds: 20))
            .fold<BytesBuilder>(
              BytesBuilder(copy: false),
              (builder, chunk) => builder..add(chunk),
            );
        if (bytes.length > 5 * 1024 * 1024) {
          throw const HttpException('Team profile is too large.');
        }
        final images = parseGallery(utf8.decode(bytes.takeBytes()));
        _cache[constructorId] = images;
        return images;
      } finally {
        _pending.remove(constructorId);
      }
    });
  }

  static List<String> parseGallery(String source) {
    final urls = <String>[];
    final seen = <String>{};
    final pattern = RegExp(
      r'''https://media\.formula1\.com/image/upload/[^"'\\\s]+?\.webp''',
    );
    for (final match in pattern.allMatches(source)) {
      final url = match
          .group(0)!
          .replaceAll(r'\u0026', '&')
          .replaceFirst(RegExp(r'\\+$'), '');
      if (!url.contains('w_3200')) continue;
      if (!url.contains('/trackside-images/')) continue;
      if (url.contains('/sponsors/') ||
          url.contains('/logo/') ||
          url.contains('/common/f1/')) {
        continue;
      }
      if (seen.add(url)) urls.add(url);
      if (urls.length == 8) break;
    }
    return List.unmodifiable(urls);
  }

  void dispose() {
    _client.close(force: true);
    _pending.clear();
    _cache.clear();
  }
}
