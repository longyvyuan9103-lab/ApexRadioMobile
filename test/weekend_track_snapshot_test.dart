import 'package:apex_radio/data/formula1/formula1_weekend_repository.dart';
import 'package:apex_radio/data/race_header_images.dart';
import 'package:apex_radio/domain/weekend_schedule.dart';
import 'package:apex_radio/pages/paddock_page.dart';
import 'package:apex_radio/widgets/network_media.dart';
import 'package:apex_radio/widgets/weekend_track_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

import 'support/fake_services.dart';

void main() {
  testWidgets('赛道快照显示最近已完成阶段的官方照片', (tester) async {
    await mockNetworkImagesFor(() async {
      final now = DateTime.utc(2026, 12, 4, 11);
      final race = buildTestSeason().races.last;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeekendTrackSnapshot(
              race: race,
              repository: _FakeWeekendRepository(_schedule()),
              now: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('赛道快照'), findsOneWidget);
      expect(find.text('第一次练习 · Formula 1 官方赛事照片'), findsOneWidget);
      final photos = tester
          .widgetList<NetworkMedia>(find.byType(NetworkMedia))
          .map((widget) => widget.url)
          .whereType<String>()
          .toList();
      expect(photos, contains(_practicePhoto));
      expect(photos, isNot(contains(_qualifyingPhoto)));
    });
  });

  testWidgets('赛道快照请求失败时显示其他赛事备用照片', (tester) async {
    await mockNetworkImagesFor(() async {
      final race = buildTestSeason().races.last;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeekendTrackSnapshot(
              race: race,
              repository: _FailingWeekendRepository(),
              now: () => DateTime.utc(2026, 12, 4, 11),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('实时更新暂不可用，当前显示备用赛事照片。'), findsOneWidget);
      final photos = tester
          .widgetList<NetworkMedia>(find.byType(NetworkMedia))
          .map((widget) => widget.url)
          .whereType<String>()
          .toList();
      expect(photos, contains(raceHeaderImage(race.circuitId)));
    });
  });

  testWidgets('车手详情页接入当前赛事赛道快照', (tester) async {
    await mockNetworkImagesFor(() async {
      final season = buildTestSeason();
      final race = season.races.last;
      await tester.pumpWidget(
        MaterialApp(
          home: DriverDetailPage(
            driver: season.standings.first,
            season: season.season,
            currentRace: race,
            weekendRepository: _FakeWeekendRepository(_schedule()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('赛道快照'), findsOneWidget);
      expect(find.byKey(const Key('weekend-track-snapshot')), findsOneWidget);
    });
  });
}

class _FakeWeekendRepository implements WeekendScheduleRepository {
  _FakeWeekendRepository(this.schedule);

  final OfficialWeekendSchedule schedule;

  @override
  Future<OfficialWeekendSchedule> fetchForCircuit(
    String circuitId, {
    String season = '',
  }) async {
    return schedule;
  }

  @override
  void dispose() {}
}

class _FailingWeekendRepository implements WeekendScheduleRepository {
  @override
  Future<OfficialWeekendSchedule> fetchForCircuit(
    String circuitId, {
    String season = '',
  }) {
    throw const WeekendDataException('offline');
  }

  @override
  void dispose() {}
}

OfficialWeekendSchedule _schedule() {
  return OfficialWeekendSchedule(
    sourceUrl: 'https://www.formula1.com/en/racing/2026/united-arab-emirates',
    sessions: [
      WeekendSessionWindow(
        name: '第一次练习',
        start: DateTime.utc(2026, 12, 4, 9, 30),
        end: DateTime.utc(2026, 12, 4, 10, 30),
      ),
      WeekendSessionWindow(
        name: '排位赛',
        start: DateTime.utc(2026, 12, 5, 14),
        end: DateTime.utc(2026, 12, 5, 15),
      ),
    ],
    backgroundImageUrls: const [_practicePhoto, _qualifyingPhoto],
  );
}

const _practicePhoto =
    'https://media.formula1.com/image/upload/v1/trackside-images/2026/'
    'F1_Grand_Prix_of_Abu_Dhabi___Practice/practice.jpg';
const _qualifyingPhoto =
    'https://media.formula1.com/image/upload/v1/trackside-images/2026/'
    'F1_Grand_Prix_of_Abu_Dhabi___Qualifying/qualifying.jpg';
