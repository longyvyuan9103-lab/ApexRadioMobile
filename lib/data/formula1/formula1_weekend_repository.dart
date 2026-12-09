import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../api_client.dart';
import '../../domain/weekend_schedule.dart';
import '../circuit_catalog.dart';

abstract interface class WeekendScheduleRepository {
  /// Reads the official weekend schedule of a circuit.
  ///
  /// The season names the season of the race, because the official site
  /// publishes one page per race per season and the page of the season of
  /// the race is the one that carries its sessions and its photos.
  Future<OfficialWeekendSchedule> fetchForCircuit(
    String circuitId, {
    String season = '',
  });

  void dispose();
}

class Formula1WeekendRepository implements WeekendScheduleRepository {
  Formula1WeekendRepository({HttpClient? client})
    : _client = createApiClient(client: client);

  final HttpClient _client;

  /// The official page of a circuit for the season of the race.
  ///
  /// The official site publishes one page per race per season, so the
  /// season decides which page the app reads. A circuit the app does not
  /// know has no page and returns nothing.
  static String? officialUrlFor(String circuitId, String season) =>
      circuitFactsFor(circuitId.replaceAll('-', '_'), season: season)
          ?.officialUrl;

  @override
  Future<OfficialWeekendSchedule> fetchForCircuit(
    String circuitId, {
    String season = '',
  }) async {
    final url = officialUrlFor(circuitId, season);
    if (url == null) {
      throw const WeekendDataException('当前赛道没有已核实的 Formula 1 官方赛程页。');
    }
    final uri = Uri.parse(url);
    try {
      final request = await _client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw WeekendDataException(
          'Formula 1 官方赛程页返回错误（HTTP ${response.statusCode}）。',
        );
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 5 * 1024 * 1024) {
        throw const WeekendDataException('Formula 1 官方赛程页超过允许的大小。');
      }
      final schedule = parseOfficialWeekend(
        utf8.decode(bytes.takeBytes()),
        sourceUrl: uri.toString(),
        season: season,
      );
      if (schedule.sessions.isEmpty) {
        throw const WeekendDataException('Formula 1 官方赛程页没有返回周末阶段。');
      }
      return schedule;
    } on WeekendDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw WeekendDataException('Formula 1 官方赛程连接超时。', error);
    } on SocketException catch (error) {
      throw WeekendDataException('无法连接 Formula 1 官方赛程。', error);
    } on FormatException catch (error) {
      throw WeekendDataException('Formula 1 官方赛程数据无法识别。', error);
    } on HttpException catch (error) {
      throw WeekendDataException('Formula 1 官方赛程暂时不可用。', error);
    }
  }

  /// Reads the weekend schedule and the photos of an official race page.
  ///
  /// The season names the season of the race. When it is not given, the
  /// season is read from the address of the page, because the official
  /// site writes the season of the race into its path.
  static OfficialWeekendSchedule parseOfficialWeekend(
    String source, {
    required String sourceUrl,
    String season = '',
  }) {
    final document = html_parser.parse(source);
    final sessions = <WeekendSessionWindow>[];
    for (final script in document.querySelectorAll(
      'script[type="application/ld+json"]',
    )) {
      try {
        final decoded = jsonDecode(script.text);
        _collectSportsEvents(decoded, sessions);
      } on FormatException {
        // Unrelated JSON-LD blocks do not invalidate the official schedule.
      }
    }
    sessions.sort((a, b) => a.start.compareTo(b.start));
    final raceName = _raceNameFromSessions(document);
    return OfficialWeekendSchedule(
      sourceUrl: sourceUrl,
      sessions: List.unmodifiable(sessions),
      backgroundImageUrls: _weekendPhotos(
        document,
        source,
        raceName,
        season.isNotEmpty ? season : _seasonOfPage(sourceUrl),
      ),
    );
  }

  /// The season the official page of a race belongs to.
  ///
  /// The path of the page names the season of the race, so the photos of
  /// that page are the photos of that season.
  static String _seasonOfPage(String sourceUrl) {
    final match = RegExp(r'/racing/(\d{4})/').firstMatch(sourceUrl);
    return match?.group(1) ?? '';
  }

  static String? _raceNameFromSessions(dom.Document document) {
    for (final script in document.querySelectorAll(
      'script[type="application/ld+json"]',
    )) {
      try {
        final decoded = jsonDecode(script.text);
        if (decoded is! Map<String, dynamic>) continue;
        final subs = decoded['subEvent'];
        if (subs is! List<dynamic> || subs.isEmpty) continue;
        final first = subs.first;
        if (first is! Map<String, dynamic>) continue;
        final name = first['name']?.toString() ?? '';
        final separator = name.indexOf(' - ');
        if (separator < 0) continue;
        return name
            .substring(separator + 3)
            .replaceFirst(RegExp(r'\s+\d{4}$'), '');
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  static List<String> _weekendPhotos(
    dom.Document document,
    String source,
    String? raceName,
    String season,
  ) {
    if (raceName == null || raceName.isEmpty) return const [];
    final raceLabel = raceName.split(' Grand Prix').first;
    final eventKey = _normalizeImageKey(raceLabel);
    final candidates = <String>{};
    for (final image in document.querySelectorAll(
      'link[rel="preload"][as="image"], img[src], source[srcset]',
    )) {
      final href =
          image.attributes['href'] ??
          image.attributes['src'] ??
          image.attributes['srcset']?.split(',').first.trim().split(' ').first;
      if (href == null || !href.contains('/trackside-images/')) continue;
      if (!_normalizeImageKey(Uri.decodeFull(href)).contains(eventKey)) {
        continue;
      }
      if (href.startsWith('https://media.formula1.com/')) {
        candidates.add(href);
      }
    }
    for (final match in RegExp(
      r'''https://media\.formula1\.com/[^"'\\\s<]+''',
    ).allMatches(source)) {
      final href = match
          .group(0)!
          .replaceAll(r'\u0026', '&')
          .replaceFirst(RegExp(r'\\+$'), '');
      if (!href.contains('/trackside-images/')) continue;
      if (!_normalizeImageKey(Uri.decodeFull(href)).contains(eventKey)) {
        continue;
      }
      candidates.add(href);
    }
    final bestByAsset = <String, String>{};
    for (final candidate in candidates) {
      final assetMatch = RegExp(
        r'/([^/]+?)(?:\.(?:webp|jpg|jpeg|png))?$',
        caseSensitive: false,
      ).firstMatch(candidate);
      final assetId = assetMatch?.group(1) ?? candidate;
      final current = bestByAsset[assetId];
      if (current == null ||
          _photoScore(candidate, season) > _photoScore(current, season)) {
        bestByAsset[assetId] = candidate;
      }
    }
    final ordered = bestByAsset.values.toList()
      ..sort((a, b) {
        final score = _photoScore(b, season).compareTo(_photoScore(a, season));
        if (score != 0) return score;
        return _photoVersion(b).compareTo(_photoVersion(a));
      });
    // Keep enough event photos for the latest-stage filter. The presentation
    // layer still limits each stage gallery to five images.
    return List.unmodifiable(ordered.take(20));
  }

  /// The score of a photo of the official site.
  ///
  /// The official site keeps the photos of a race under the season of that
  /// race, so the photo of the season of the race is the one that matches
  /// and the photos of the other seasons do not.
  static int _photoScore(String url, String season) {
    var score = 0;
    if (season.isNotEmpty && url.contains('/$season/')) score += 4;
    if (url.contains('/f_auto/')) score += 2;
    if (!url.contains('w_352')) score += 1;
    return score;
  }

  static int _photoVersion(String url) {
    final match = RegExp(r'/v(\d+)/').firstMatch(url);
    return int.tryParse(match?.group(1) ?? '') ?? 0;
  }

  static String _normalizeImageKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  static void _collectSportsEvents(
    Object? value,
    List<WeekendSessionWindow> result,
  ) {
    if (value is List<dynamic>) {
      for (final item in value) {
        _collectSportsEvents(item, result);
      }
      return;
    }
    if (value is! Map<String, dynamic>) return;
    final subs = value['subEvent'];
    if (subs is List<dynamic>) {
      for (final sub in subs) {
        _addSession(sub, result);
      }
    }
    final graph = value['@graph'];
    if (graph is List<dynamic>) {
      for (final item in graph) {
        _collectSportsEvents(item, result);
      }
    }
  }

  static void _addSession(Object? value, List<WeekendSessionWindow> result) {
    if (value is! Map<String, dynamic>) return;
    final rawName = value['name']?.toString() ?? '';
    final start = DateTime.tryParse(value['startDate']?.toString() ?? '');
    final end = DateTime.tryParse(value['endDate']?.toString() ?? '');
    final name = _sessionName(rawName);
    if (name == null || start == null || end == null || !end.isAfter(start)) {
      return;
    }
    if (result.any(
      (session) => session.name == name && session.start == start,
    )) {
      return;
    }
    result.add(
      WeekendSessionWindow(name: name, start: start.toUtc(), end: end.toUtc()),
    );
  }

  static String? _sessionName(String raw) {
    final name = raw.toLowerCase();
    if (name.startsWith('practice 1')) return '第一次练习';
    if (name.startsWith('practice 2')) return '第二次练习';
    if (name.startsWith('practice 3')) return '第三次练习';
    if (name.startsWith('sprint qualifying') ||
        name.startsWith('sprint shootout')) {
      return '冲刺排位';
    }
    if (name.startsWith('sprint')) return '冲刺赛';
    if (name.startsWith('qualifying')) return '排位赛';
    if (name.startsWith('race')) return '正赛';
    return null;
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}

class WeekendDataException implements Exception {
  const WeekendDataException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
