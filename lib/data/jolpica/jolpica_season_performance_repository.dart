import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/season_performance.dart';
import '../race_repository.dart';
import '../season_performance_repository.dart';

class JolpicaSeasonPerformanceRepository
    implements SeasonPerformanceRepository {
  JolpicaSeasonPerformanceRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static final _uri = Uri.parse(
    'https://api.jolpi.ca/ergast/f1/current/results.json?limit=100',
  );
  final HttpClient _client;

  @override
  Future<SeasonPerformance> fetchCurrentPerformance() async {
    try {
      final request = await _client.getUrl(_uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode == HttpStatus.tooManyRequests) {
        await response.drain<void>();
        throw const RaceDataException('赛季表现请求过于频繁，请稍后重试。');
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw RaceDataException('赛季表现服务返回错误（HTTP ${response.statusCode}）。');
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 5 * 1024 * 1024) {
        throw const RaceDataException('赛季表现数据超过允许的大小。');
      }
      final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (decoded is! Map<String, dynamic>) {
        throw const RaceDataException('赛季表现数据根节点格式错误。');
      }
      return fromResponse(decoded);
    } on RaceDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw RaceDataException('赛季表现连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw RaceDataException('无法连接赛季表现服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw RaceDataException('赛季表现数据格式无法识别。', error);
    } on HttpException catch (error) {
      throw RaceDataException('赛季表现服务暂时不可用。', error);
    }
  }

  static SeasonPerformance fromResponse(
    Map<String, dynamic> response, {
    DateTime? fetchedAt,
  }) {
    try {
      final raceTable = response['MRData']?['RaceTable'];
      if (raceTable is! Map<String, dynamic>) {
        throw const RaceDataException('赛季表现缺少 RaceTable。');
      }
      final races = raceTable['Races'];
      if (races is! List<dynamic>) {
        throw const RaceDataException('赛季表现缺少 Races。');
      }
      final drivers = <String, _Accumulator>{};
      final teams = <String, _Accumulator>{};
      for (final raceValue in races) {
        if (raceValue is! Map<String, dynamic>) continue;
        final results = raceValue['Results'];
        if (results is! List<dynamic>) continue;
        for (final resultValue in results) {
          if (resultValue is! Map<String, dynamic>) continue;
          final driver = resultValue['Driver'];
          final constructor = resultValue['Constructor'];
          if (driver is! Map<String, dynamic> ||
              constructor is! Map<String, dynamic>) {
            continue;
          }
          final driverId = driver['driverId']?.toString() ?? '';
          final teamId = constructor['constructorId']?.toString() ?? '';
          if (driverId.isEmpty || teamId.isEmpty) continue;
          final driverName =
              '${driver['givenName'] ?? ''} ${driver['familyName'] ?? ''}'
                  .trim();
          final teamName = constructor['name']?.toString() ?? teamId;
          final status = resultValue['status']?.toString() ?? '';
          final finished = status == 'Finished' || status.startsWith('+');
          final position = int.tryParse(
            resultValue['position']?.toString() ?? '',
          );
          final points =
              double.tryParse(resultValue['points']?.toString() ?? '') ?? 0;
          final podium = finished && position != null && position <= 3;
          drivers
              .putIfAbsent(driverId, () => _Accumulator(driverId, driverName))
              .add(finished: finished, podium: podium, points: points);
          teams
              .putIfAbsent(teamId, () => _Accumulator(teamId, teamName))
              .add(finished: finished, podium: podium, points: points);
        }
      }
      return SeasonPerformance(
        season: raceTable['season']?.toString() ?? '',
        drivers: List.unmodifiable(
          drivers.values.map((value) => value.build()).toList()
            ..sort((a, b) => b.points.compareTo(a.points)),
        ),
        teams: List.unmodifiable(
          teams.values.map((value) => value.build()).toList()
            ..sort((a, b) => b.points.compareTo(a.points)),
        ),
        fetchedAt: fetchedAt ?? DateTime.now(),
      );
    } on RaceDataException {
      rethrow;
    } on Object catch (error) {
      throw RaceDataException('赛季表现数据格式无法识别。', error);
    }
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}

class _Accumulator {
  _Accumulator(this.id, this.name);

  final String id;
  final String name;
  var starts = 0;
  var finishes = 0;
  var dnfs = 0;
  var podiums = 0;
  var points = 0.0;

  void add({
    required bool finished,
    required bool podium,
    required double points,
  }) {
    starts++;
    if (finished) {
      finishes++;
    } else {
      dnfs++;
    }
    if (podium) podiums++;
    this.points += points;
  }

  SeasonPerformanceEntry build() => SeasonPerformanceEntry(
    id: id,
    name: name,
    starts: starts,
    finishes: finishes,
    dnfs: dnfs,
    podiums: podiums,
    points: points,
  );
}
