import 'dart:convert';

import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:apex_radio/data/f1official/official_circuit_map.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The official site names a race weekend by the path of its page. The
/// Bahrain path is shared by two circuits: the race of 2026 was held at
/// Sepang and the race of 2027 is back at the Bahrain International Circuit.
/// These tests keep the two apart, because a wrong circuit id shows the
/// outline of the wrong track.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('officialCircuitId', () {
    test('2027 赛季的巴林站指向巴林赛道', () {
      expect(officialCircuitId('bahrain', track: 'Sakhir'), 'bahrain');
      expect(
        officialCircuitId('bahrain', track: 'Bahrain International Circuit'),
        'bahrain',
      );
      expect(officialCircuitId('bahrain', track: 'Bahrain'), 'bahrain');
    });

    test('2026 赛季在马来西亚举办的巴林站仍指向雪邦', () {
      expect(officialCircuitId('bahrain', track: 'Kuala Lumpur'), 'sepang');
      expect(officialCircuitId('bahrain', track: 'kuala lumpur'), 'sepang');
    });

    test('没有赛道名时按 2027 的举办地处理', () {
      expect(officialCircuitId('bahrain'), 'bahrain');
    });

    test('已知站点位不受赛道名影响', () {
      expect(officialCircuitId('monaco'), 'monaco');
      expect(officialCircuitId('monaco', track: 'Monaco'), 'monaco');
      expect(officialCircuitId('great-britain'), 'silverstone');
      expect(officialCircuitId('saudi-arabia'), 'jeddah');
      expect(officialCircuitId('portugal'), 'portimao');
      expect(officialCircuitId('turkey'), 'istanbul');
    });

    test('雪邦不是官方站点位，只有巴林站带赛道名时才是它', () {
      expect(officialCircuitId('sepang'), '');
      expect(officialCircuitId('bahrain', track: 'Kuala Lumpur'), 'sepang');
    });

    test('未知站点位返回空串而不是别的赛道', () {
      expect(officialCircuitId('not_a_real_race'), '');
      expect(officialCircuitId('not_a_real_race', track: 'Sakhir'), '');
    });
  });

  group('巴林赛道资产', () {
    test('目录登记了巴林赛道的事实与轮廓路径', () {
      final facts = circuitFactsFor('bahrain');
      expect(facts, isNotNull);
      expect(facts!.circuitId, 'bahrain');
      expect(facts.outlineAsset, 'assets/circuits/bahrain.json');
      expect(facts.lengthKm, 5.412);
      expect(facts.laps, 57);
      expect(facts.raceDistanceKm, 308.238);
      expect(facts.officialUrl, contains('/racing/2027/bahrain'));
      expect(facts.lapsDistanceSeason, 2025);
    });

    test('轮廓资产可被解析且是一条足够长的折线', () async {
      final source = await rootBundle.loadString('assets/circuits/bahrain.json');
      final decoded = jsonDecode(source) as Map<String, dynamic>;
      expect(decoded['type'], 'FeatureCollection');
      final features = decoded['features'] as List<dynamic>;
      expect(features, isNotEmpty);
      final feature = features.first as Map<String, dynamic>;
      final properties = feature['properties'] as Map<String, dynamic>;
      expect(properties['Name'], 'Bahrain International Circuit');
      final geometry = feature['geometry'] as Map<String, dynamic>;
      expect(geometry['type'], 'LineString');
      final coordinates = geometry['coordinates'] as List<dynamic>;
      expect(coordinates.length, greaterThan(50));
    });
  });
}
