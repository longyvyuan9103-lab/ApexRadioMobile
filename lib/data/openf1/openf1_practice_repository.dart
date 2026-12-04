import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/session_result.dart';
import '../f1_media_catalog.dart';
import '../race_repository.dart';
import '../race_result_repository.dart';

/// Practice and qualifying results from OpenF1. Jolpica remains the schedule,
/// race and sprint authority; this repository handles no other session types.
class OpenF1PracticeRepository implements RaceResultRepository {
  OpenF1PracticeRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static final _baseUri = Uri.parse('https://api.openf1.org/v1/');
  final HttpClient _client;
  final _sessionsByYear = <int, Future<List<Map<String, dynamic>>>>{};

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    if (!type.isPractice && type != SessionResultType.qualifying) {
      throw ArgumentError.value(type, 'type', 'OpenF1 此适配器只处理练习赛和排位赛');
    }
    try {
      final year = season == 'current'
          ? (sessionStart ?? DateTime.now()).year
          : int.parse(season);
      if (force) _sessionsByYear.remove(year);
      final sessions = await (_sessionsByYear[year] ??= _fetchSessions(year));
      final session = _matchSession(sessions, type, sessionStart);
      if (session == null) return _empty(season, round, type);
      final key = session['session_key'];
      if (key is! num) throw const RaceDataException('OpenF1 会话编号缺失。');
      final results = await _getJsonList(
        _baseUri.resolve('session_result?session_key=$key'),
      );
      final drivers = await _getJsonList(
        _baseUri.resolve('drivers?session_key=$key'),
      );
      return fromResponses(
        season: year.toString(),
        round: round,
        type: type,
        session: session,
        resultsResponse: results,
        driversResponse: drivers,
      );
    } on RaceDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw RaceDataException('OpenF1 服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw RaceDataException('无法连接 OpenF1，请检查网络。', error);
    } on FormatException catch (error) {
      throw RaceDataException('OpenF1 返回了无法识别的数据。', error);
    } on HttpException catch (error) {
      throw RaceDataException('OpenF1 暂时不可用，请稍后重试。', error);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchSessions(int year) async {
    try {
      return await _getJsonList(_baseUri.resolve('sessions?year=$year'));
    } on Object {
      _sessionsByYear.remove(year);
      rethrow;
    }
  }

  static Map<String, dynamic>? _matchSession(
    List<Map<String, dynamic>> sessions,
    SessionResultType type,
    DateTime? start,
  ) {
    final name = switch (type) {
      SessionResultType.practice1 => 'Practice 1',
      SessionResultType.practice2 => 'Practice 2',
      SessionResultType.practice3 => 'Practice 3',
      SessionResultType.qualifying => 'Qualifying',
      _ => '',
    };
    final candidates = sessions.where((row) => row['session_name'] == name);
    if (start == null) return null;
    Map<String, dynamic>? closest;
    var closestDistance = const Duration(days: 365 * 100);
    for (final row in candidates) {
      final date = DateTime.tryParse(row['date_start']?.toString() ?? '');
      if (date == null) continue;
      final distance = date.toUtc().difference(start.toUtc()).abs();
      if (distance < closestDistance) {
        closest = row;
        closestDistance = distance;
      }
    }
    // The schedule and OpenF1 should agree on the session instant. A generous
    // tolerance handles source corrections without selecting another Grand Prix.
    return closestDistance <= const Duration(hours: 12) ? closest : null;
  }

  static SessionResult fromResponses({
    required String season,
    required int round,
    required SessionResultType type,
    required Map<String, dynamic> session,
    required List<dynamic> resultsResponse,
    required List<dynamic> driversResponse,
  }) {
    final drivers = <int, Map<String, dynamic>>{};
    for (final value in driversResponse) {
      if (value is! Map<String, dynamic>) continue;
      final number = value['driver_number'];
      if (number is num) drivers[number.toInt()] = value;
    }
    final entries = <SessionResultEntry>[];
    for (final value in resultsResponse) {
      if (value is! Map<String, dynamic>) continue;
      final numberValue = value['driver_number'];
      final positionValue = value['position'];
      if (numberValue is! num || positionValue is! num) continue;
      final number = numberValue.toInt();
      final driver = drivers[number] ?? const <String, dynamic>{};
      final name = driver['full_name']?.toString() ?? '车手 $number';
      final rawDuration = value['duration'];
      final duration = rawDuration is num ? rawDuration.toDouble() : null;
      final qualifyingTimes = List<String>.generate(3, (index) {
        if (rawDuration is! List<dynamic> ||
            index >= rawDuration.length ||
            rawDuration[index] is! num) {
          return '';
        }
        return formatLapSeconds((rawDuration[index] as num).toDouble());
      });
      final rawGap = value['gap_to_leader'];
      final gap = rawGap is num ? rawGap.toDouble() : null;
      final position = positionValue.toInt();
      entries.add(
        SessionResultEntry(
          position: position,
          positionLabel: '$position',
          driverName: name,
          driverId: F1MediaCatalog.driverIdForName(name) ?? '',
          number: '$number',
          driverCode: driver['name_acronym']?.toString() ?? '',
          teamName: driver['team_name']?.toString() ?? '车队待提供',
          constructorId:
              F1MediaCatalog.constructorIdForName(
                driver['team_name']?.toString(),
              ) ??
              '',
          fastestLapLabel: type.isPractice && duration != null
              ? formatLapSeconds(duration)
              : '',
          q1: type == SessionResultType.qualifying ? qualifyingTimes[0] : '',
          q2: type == SessionResultType.qualifying ? qualifyingTimes[1] : '',
          q3: type == SessionResultType.qualifying ? qualifyingTimes[2] : '',
          gapToLeaderLabel: position > 1 && gap != null
              ? '+${gap.toStringAsFixed(3)}s'
              : '',
          laps: (value['number_of_laps'] as num?)?.toInt(),
          status: value['dnf'] == true
              ? 'DNF'
              : value['dns'] == true
              ? 'DNS'
              : value['dsq'] == true
              ? 'DSQ'
              : '',
        ),
      );
    }
    entries.sort((a, b) => a.position.compareTo(b.position));
    return SessionResult(
      season: season,
      round: round,
      raceName: session['meeting_name']?.toString() ?? '',
      type: type,
      entries: List.unmodifiable(entries),
      sourceName: 'OpenF1',
    );
  }

  static SessionResult _empty(
    String season,
    int round,
    SessionResultType type,
  ) => SessionResult(
    season: season,
    round: round,
    raceName: '',
    type: type,
    entries: const [],
    sourceName: 'OpenF1',
  );

  static String formatLapSeconds(double seconds) {
    final minutes = seconds ~/ 60;
    final remainder = seconds - minutes * 60;
    return '$minutes:${remainder.toStringAsFixed(3).padLeft(6, '0')}';
  }

  Future<List<Map<String, dynamic>>> _getJsonList(Uri uri) async {
    final request = await _client.getUrl(uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode == HttpStatus.tooManyRequests) {
      await response.drain<void>();
      throw const RaceDataException('OpenF1 请求过于频繁，请稍后刷新。');
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw RaceDataException('OpenF1 返回错误（HTTP ${response.statusCode}）。');
    }
    final bytes = await response
        .timeout(const Duration(seconds: 20))
        .fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (builder, chunk) => builder..add(chunk),
        );
    if (bytes.length > 5 * 1024 * 1024) {
      throw const RaceDataException('OpenF1 数据超过允许的大小。');
    }
    final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
    if (decoded is! List<dynamic>) {
      throw const RaceDataException('OpenF1 数据根节点格式错误。');
    }
    return [
      for (final row in decoded)
        if (row is Map<String, dynamic>) row,
    ];
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}
