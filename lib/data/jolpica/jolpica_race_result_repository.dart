import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/session_result.dart';
import '../race_repository.dart';
import '../race_result_repository.dart';

class JolpicaRaceResultRepository implements RaceResultRepository {
  JolpicaRaceResultRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static final _baseUri = Uri.parse('https://api.jolpi.ca/ergast/f1/');
  final HttpClient _client;

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    final endpoint = switch (type) {
      SessionResultType.race => 'results',
      SessionResultType.qualifying => 'qualifying',
      SessionResultType.sprint => 'sprint',
      _ => throw ArgumentError.value(type, 'type', 'Jolpica 不提供练习赛成绩'),
    };
    try {
      final response = await _getJson(
        _baseUri.resolve('$season/$round/$endpoint.json?limit=100'),
      );
      return fromResponse(response, type);
    } on RaceDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw RaceDataException('成绩服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw RaceDataException('无法连接成绩服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw RaceDataException('成绩服务返回了无效数据。', error);
    } on HttpException catch (error) {
      throw RaceDataException('成绩服务暂时不可用，请稍后重试。', error);
    }
  }

  static SessionResult fromResponse(
    Map<String, dynamic> response,
    SessionResultType type,
  ) {
    try {
      final raceTable = _requiredMap(
        _requiredMap(response['MRData'], 'MRData')['RaceTable'],
        'RaceTable',
      );
      final season = raceTable['season'] as String? ?? '';
      final round = _parseInt(raceTable['round'], 'round');
      final races = _requiredList(raceTable['Races'], 'Races');
      if (races.isEmpty) {
        return SessionResult(
          season: season,
          round: round,
          raceName: '',
          type: type,
          entries: const [],
        );
      }
      final race = _requiredMap(races.first, 'Race');
      final resultKey = switch (type) {
        SessionResultType.race => 'Results',
        SessionResultType.qualifying => 'QualifyingResults',
        SessionResultType.sprint => 'SprintResults',
        _ => throw ArgumentError.value(type, 'type', 'Jolpica 不支持练习赛'),
      };
      final rows = race[resultKey];
      final entries =
          rows is! List<dynamic>
                ? <SessionResultEntry>[]
                : [
                    for (final row in rows)
                      _parseEntry(_requiredMap(row, resultKey), type),
                  ]
            ..sort((a, b) => a.position.compareTo(b.position));
      return SessionResult(
        season: season,
        round: round,
        raceName: race['raceName'] as String? ?? '',
        type: type,
        entries: List.unmodifiable(entries),
      );
    } on RaceDataException {
      rethrow;
    } on Object catch (error) {
      throw RaceDataException('成绩数据格式无法识别。', error);
    }
  }

  static SessionResultEntry _parseEntry(
    Map<String, dynamic> row,
    SessionResultType type,
  ) {
    final driver = _requiredMap(row['Driver'], 'Driver');
    final constructor = _requiredMap(row['Constructor'], 'Constructor');
    final time = row['Time'];
    final timeMap = time is Map<String, dynamic> ? time : null;
    final fastestLap = row['FastestLap'];
    final fastestLapMap = fastestLap is Map<String, dynamic>
        ? fastestLap
        : null;
    final fastestTime = fastestLapMap?['Time'];
    final fastestTimeMap = fastestTime is Map<String, dynamic>
        ? fastestTime
        : null;
    final position = _parseInt(row['position'], 'position');
    final rawTime = timeMap?['time'] as String? ?? '';
    return SessionResultEntry(
      position: position,
      positionLabel: row['positionText'] as String? ?? '$position',
      driverName:
          '${_requiredString(driver['givenName'], 'givenName')} '
          '${_requiredString(driver['familyName'], 'familyName')}',
      driverCode: driver['code'] as String? ?? '',
      teamName: _requiredString(constructor['name'], 'Constructor.name'),
      constructorId: constructor['constructorId'] as String? ?? '',
      driverId: driver['driverId'] as String? ?? '',
      number: driver['permanentNumber'] as String? ?? '',
      grid: _parseOptionalInt(row['grid']),
      points: _parseOptionalDouble(row['points']),
      laps: _parseOptionalInt(row['laps']),
      status: row['status'] as String? ?? '',
      totalTimeMillis: _parseOptionalInt(timeMap?['millis']),
      totalTimeLabel: rawTime,
      gapToLeaderLabel: position > 1 && rawTime.startsWith('+') ? rawTime : '',
      fastestLapLabel: fastestTimeMap?['time'] as String? ?? '',
      fastestLapNumber: _parseOptionalInt(fastestLapMap?['lap']),
      q1: type == SessionResultType.qualifying
          ? row['Q1'] as String? ?? ''
          : '',
      q2: type == SessionResultType.qualifying
          ? row['Q2'] as String? ?? ''
          : '',
      q3: type == SessionResultType.qualifying
          ? row['Q3'] as String? ?? ''
          : '',
    );
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final request = await _client.getUrl(uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode == HttpStatus.tooManyRequests) {
      throw const RaceDataException('请求过于频繁，请稍后刷新。');
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw RaceDataException('成绩服务返回错误（HTTP ${response.statusCode}）。');
    }
    final bytes = await response
        .timeout(const Duration(seconds: 20))
        .fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (builder, chunk) => builder..add(chunk),
        );
    if (bytes.length > 5 * 1024 * 1024) {
      throw const RaceDataException('成绩数据超过允许的大小。');
    }
    final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
    if (decoded is! Map<String, dynamic>) {
      throw const RaceDataException('成绩数据根节点格式错误。');
    }
    return decoded;
  }

  static Map<String, dynamic> _requiredMap(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    throw RaceDataException('成绩数据缺少字段：$field');
  }

  static List<dynamic> _requiredList(Object? value, String field) {
    if (value is List<dynamic>) return value;
    throw RaceDataException('成绩数据缺少字段：$field');
  }

  static String _requiredString(Object? value, String field) {
    if (value is String && value.isNotEmpty) return value;
    throw RaceDataException('成绩数据缺少字段：$field');
  }

  static int _parseInt(Object? value, String field) {
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw RaceDataException('成绩数据数值格式错误：$field');
    }
    return parsed;
  }

  static int? _parseOptionalInt(Object? value) {
    if (value == null || value.toString().isEmpty) return null;
    return int.tryParse(value.toString());
  }

  static double? _parseOptionalDouble(Object? value) {
    if (value == null || value.toString().isEmpty) return null;
    return double.tryParse(value.toString());
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}
