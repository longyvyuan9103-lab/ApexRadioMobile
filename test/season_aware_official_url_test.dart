import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:apex_radio/data/formula1/formula1_weekend_repository.dart';
import 'package:apex_radio/domain/archive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('官方赛道页按赛季解析', () {
    test('2027 赛季读取 2027 官方页而不是 2026 官方页', () {
      expect(
        Formula1WeekendRepository.officialUrlFor('bahrain', '2027'),
        'https://www.formula1.com/en/racing/2027/bahrain',
      );
      expect(
        Formula1WeekendRepository.officialUrlFor('jeddah', '2027'),
        'https://www.formula1.com/en/racing/2027/saudi-arabia',
      );
      expect(
        Formula1WeekendRepository.officialUrlFor('silverstone', '2027'),
        'https://www.formula1.com/en/racing/2027/great-britain',
      );
    });

    test('2026 赛季仍然读取 2026 官方页', () {
      expect(
        Formula1WeekendRepository.officialUrlFor('silverstone', '2026'),
        'https://www.formula1.com/en/racing/2026/great-britain',
      );
      expect(
        Formula1WeekendRepository.officialUrlFor('miami', '2026'),
        'https://www.formula1.com/en/racing/2026/miami',
      );
    });

    test('工程没有登记的赛季回退到该赛道的基础官方页', () {
      expect(
        Formula1WeekendRepository.officialUrlFor('albert_park', '2019'),
        'https://www.formula1.com/en/racing/2026/australia',
      );
    });

    test('工程不认识的赛道没有官方页', () {
      expect(
        Formula1WeekendRepository.officialUrlFor('unknown_circuit', '2027'),
        isNull,
      );
    });

    test('未给赛季时读取该赛道的基础官方页', () {
      expect(
        Formula1WeekendRepository.officialUrlFor('silverstone', ''),
        'https://www.formula1.com/en/racing/2026/great-britain',
      );
    });

    test('历年详情页按年份取官方页，未登记年份回退到基础官方页', () {
      expect(
        circuitFactsFor('silverstone', season: '2027')?.officialUrl,
        'https://www.formula1.com/en/racing/2027/great-britain',
      );
      expect(
        circuitFactsFor('silverstone', season: '2019')?.officialUrl,
        'https://www.formula1.com/en/racing/2026/great-britain',
      );
    });
  });

  group('官方照片按请求赛季排序', () {
    test('请求 2027 时 2027 的照片排在 2026 的照片之前', () {
      final schedule = Formula1WeekendRepository.parseOfficialWeekend(
        _officialPage,
        sourceUrl: 'https://www.formula1.com/en/racing/2027/united-arab-emirates',
        season: '2027',
      );

      expect(schedule.backgroundImageUrls, isNotEmpty);
      expect(schedule.backgroundImageUrls.first, contains('/2027/'));
    });

    test('请求 2026 时 2026 的照片排在 2027 的照片之前', () {
      final schedule = Formula1WeekendRepository.parseOfficialWeekend(
        _officialPage,
        sourceUrl: 'https://www.formula1.com/en/racing/2026/united-arab-emirates',
        season: '2026',
      );

      expect(schedule.backgroundImageUrls, isNotEmpty);
      expect(schedule.backgroundImageUrls.first, contains('/2026/'));
    });
  });

  group('官方赛道页请求按赛季取地址', () {
    test('2027 赛季请求实际访问 2027 官方页', () async {
      final client = _FakeHttpClient(_officialPage);
      final repository = Formula1WeekendRepository(client: client);

      final schedule = await repository.fetchForCircuit(
        'bahrain',
        season: '2027',
      );

      expect(
        client.requested.map((url) => url.toString()),
        ['https://www.formula1.com/en/racing/2027/bahrain'],
      );
      expect(
        schedule.sourceUrl,
        'https://www.formula1.com/en/racing/2027/bahrain',
      );
      expect(schedule.sessions, isNotEmpty);
      repository.dispose();
    });

    test('2026 赛季请求仍然访问 2026 官方页', () async {
      final client = _FakeHttpClient(_officialPage);
      final repository = Formula1WeekendRepository(client: client);

      await repository.fetchForCircuit('silverstone', season: '2026');

      expect(
        client.requested.map((url) => url.toString()),
        ['https://www.formula1.com/en/racing/2026/great-britain'],
      );
      repository.dispose();
    });

    test('历史赛季详情页按年份取官方链接，未登记年份回退到已登记赛季', () {
      const race = ArchiveRace(
        id: 1,
        year: 2019,
        round: 1,
        date: '2019-03-17',
        grandPrixName: 'Australian Grand Prix',
        officialName: 'Formula 1 Rolex Australian Grand Prix 2019',
        circuitName: 'Albert Park Circuit',
        courseLengthKm: 5.278,
        laps: 58,
        distanceKm: 306.122,
        circuitId: 'albert-park',
      );

      expect(
        circuitFactsFor(
          race.circuitId.replaceAll('-', '_'),
          season: '${race.year}',
        )?.officialUrl,
        'https://www.formula1.com/en/racing/2026/australia',
      );
    });
  });
}

const _officialPage = '''
<html><head>
<link rel="preload" as="image" href="https://media.formula1.com/image/upload/t_16by9North/f_auto/q_auto/v1796391161/trackside-images/2026/F1_Grand_Prix_of_Abu_Dhabi___Practice/2308239258.jpg"/>
<link rel="preload" as="image" href="https://media.formula1.com/image/upload/t_16by9North/q_auto/v1796391162/trackside-images/2027/F1_Grand_Prix_of_Abu_Dhabi___Practice/2308239259.jpg"/>
<script type="application/ld+json">
{
  "@context": "http://schema.org",
  "@type": "SportsEvent",
  "name": "FORMULA 1 ETIHAD AIRWAYS ABU DHABI GRAND PRIX 2027",
  "subEvent": [
    {"@type":"SportsEvent","name":"Practice 1 - Abu Dhabi Grand Prix","startDate":"2027-12-03T09:30:00.000Z","endDate":"2027-12-03T10:30:00.000Z"},
    {"@type":"SportsEvent","name":"Race - Abu Dhabi Grand Prix","startDate":"2027-12-05T13:00:00.000Z","endDate":"2027-12-05T15:00:00.000Z"}
  ]
}
</script>
</head><body></body></html>
''';

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this.body);

  final String body;
  final List<Uri> requested = [];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requested.add(url);
    return _FakeHttpRequest(body);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpRequest implements HttpClientRequest {
  _FakeHttpRequest(this.body);

  final String body;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _FakeHttpResponse(body);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, String> values = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    values[name] = value.toString();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpResponse(this.body);

  final String body;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([
      utf8.encode(body),
    ]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
