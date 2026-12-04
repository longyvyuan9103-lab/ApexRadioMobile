import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'f1_media_catalog.dart';

class DriverEditorialRepository {
  DriverEditorialRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final HttpClient _client;
  final _cache = <String, List<String>>{};
  final _pending = <String, Future<List<String>>>{};

  Future<List<String>> fetchGallery(
    String driverId, {
    bool forceRefresh = false,
  }) {
    final cached = _cache[driverId];
    if (!forceRefresh && cached != null) return Future.value(cached);
    return _pending.putIfAbsent(driverId, () async {
      try {
        final profile = F1MediaCatalog.driverProfile(driverId);
        if (profile == null) return const <String>[];
        final request = await _client.getUrl(Uri.parse(profile));
        request.headers.set(HttpHeaders.acceptHeader, 'text/html');
        final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>();
          throw HttpException('Driver profile returned ${response.statusCode}');
        }
        final bytes = await response
            .timeout(const Duration(seconds: 20))
            .fold<BytesBuilder>(
              BytesBuilder(copy: false),
              (builder, chunk) => builder..add(chunk),
            );
        if (bytes.length > 3 * 1024 * 1024) {
          throw const HttpException('Driver profile is too large.');
        }
        final images = mergeGallery(
          driverId,
          parseGallery(utf8.decode(bytes.takeBytes())),
        );
        _cache[driverId] = images;
        return images;
      } finally {
        _pending.remove(driverId);
      }
    });
  }

  /// Extracts the large images in the official profile's editorial gallery.
  /// Small related-news cards and sponsor assets are deliberately excluded.
  static List<String> parseGallery(String source) {
    final urls = <String>[];
    final seen = <String>{};
    final pattern = RegExp(
      r'https://media\.formula1\.com/image/upload/[^"\\\s]+?\.webp',
    );
    for (final match in pattern.allMatches(source)) {
      final url = match.group(0)!;
      if (!url.contains('w_3200') ||
          (!url.contains('/trackside-images/') &&
              !url.contains('/fom-website/'))) {
        continue;
      }
      final normalized = Uri.parse(url).toString();
      if (seen.add(normalized)) urls.add(normalized);
      if (urls.length == 8) break;
    }
    return List.unmodifiable(urls);
  }

  static List<String> mergeGallery(
    String driverId,
    List<String> editorialImages,
  ) {
    return <String>{
      ...F1MediaCatalog.driverGallery(driverId),
      ...editorialImages,
    }.take(8).toList(growable: false);
  }

  void dispose() {
    _client.close(force: true);
    _pending.clear();
    _cache.clear();
  }
}
