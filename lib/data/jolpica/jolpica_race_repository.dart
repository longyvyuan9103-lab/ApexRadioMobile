import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/race.dart';
import '../race_repository.dart';
import 'jolpica_mapper.dart';

class JolpicaRaceRepository implements RaceRepository {
  JolpicaRaceRepository({HttpClient? client})
    : _client = client ?? HttpClient() {
    _client.userAgent = 'ApexRadio/0.1.0';
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  static final _baseUri = Uri.parse('https://api.jolpi.ca/ergast/f1/');
  final HttpClient _client;

  @override
  Future<SeasonData> fetchCurrentSeason() async {
    try {
      final responses = await Future.wait([
        _getJson(_baseUri.resolve('current.json?limit=100')),
        _getJson(_baseUri.resolve('current/driverstandings.json?limit=100')),
        _getJson(
          _baseUri.resolve('current/constructorstandings.json?limit=100'),
        ),
      ]);
      return JolpicaMapper.fromResponses(
        racesResponse: responses[0],
        standingsResponse: responses[1],
        constructorStandingsResponse: responses[2],
        fetchedAt: DateTime.now(),
      );
    } on RaceDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw RaceDataException('赛事服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw RaceDataException('无法连接赛事服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw RaceDataException('赛事服务返回了无效数据。', error);
    } on HttpException catch (error) {
      throw RaceDataException('赛事服务暂时不可用，请稍后重试。', error);
    }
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
      throw RaceDataException('赛事服务返回错误（HTTP ${response.statusCode}）。');
    }

    final bytes = await response
        .timeout(const Duration(seconds: 20))
        .fold<BytesBuilder>(
          BytesBuilder(copy: false),
          (builder, chunk) => builder..add(chunk),
        );
    if (bytes.length > 5 * 1024 * 1024) {
      throw const RaceDataException('赛事数据超过允许的大小。');
    }
    final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
    if (decoded is! Map<String, dynamic>) {
      throw const RaceDataException('赛事数据根节点格式错误。');
    }
    return decoded;
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}
