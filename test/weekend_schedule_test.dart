import 'package:apex_radio/data/formula1/formula1_weekend_repository.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/weekend_schedule.dart';
import 'package:apex_radio/widgets/network_media.dart';
import 'package:apex_radio/widgets/race_countdown_card.dart';
import 'package:apex_radio/widgets/weekend_live_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

import 'support/fake_services.dart';

void main() {
  test('解析 Formula 1 官方周末阶段及完整开始结束时间', () {
    final schedule = Formula1WeekendRepository.parseOfficialWeekend(
      _officialPage,
      sourceUrl: 'https://www.formula1.com/en/racing/2026/united-arab-emirates',
    );

    expect(schedule.sessions, hasLength(5));
    expect(schedule.sessions.map((session) => session.name), [
      '第一次练习',
      '第二次练习',
      '第三次练习',
      '排位赛',
      '正赛',
    ]);
    expect(schedule.sessions.first.start, DateTime.utc(2026, 12, 4, 9, 30));
    expect(schedule.sessions.first.end, DateTime.utc(2026, 12, 4, 10, 30));
    expect(
      schedule.backgroundImageUrl,
      contains('trackside-images/2026/F1_Grand_Prix_of_Abu_Dhabi___Practice'),
    );
  });

  test('周末前倒计时指向第一次练习', () {
    final schedule = _schedule();
    final snapshot = schedule.snapshotAt(DateTime.utc(2026, 12, 3, 8, 30));

    expect(snapshot.statusLabel, '下一站');
    expect(snapshot.title, '距第一次练习还有');
    expect(snapshot.target, DateTime.utc(2026, 12, 4, 9, 30));
    expect(snapshot.isLive, isFalse);
  });

  test('官方阶段窗口内切换为进行中并倒计时到阶段结束', () {
    final schedule = _schedule();
    final snapshot = schedule.snapshotAt(DateTime.utc(2026, 12, 4, 9, 45));

    expect(snapshot.statusLabel, '进行中');
    expect(snapshot.title, '第一次练习进行中');
    expect(snapshot.target, DateTime.utc(2026, 12, 4, 10, 30));
    expect(
      snapshot.remainingAt(DateTime.utc(2026, 12, 4, 9, 45)),
      const Duration(minutes: 45),
    );
  });

  test('阶段之间倒计时指向下一阶段且赛事状态仍为进行中', () {
    final schedule = _schedule();
    final snapshot = schedule.snapshotAt(DateTime.utc(2026, 12, 4, 11));

    expect(snapshot.statusLabel, '进行中');
    expect(snapshot.title, '距第二次练习还有');
    expect(snapshot.target, DateTime.utc(2026, 12, 4, 13));
  });

  test('背景照片按最近完成阶段筛选为三至五张', () {
    final schedule = OfficialWeekendSchedule(
      sourceUrl: 'https://www.formula1.com/en/racing/2026/test',
      sessions: [
        WeekendSessionWindow(
          name: '第一次练习',
          start: DateTime.utc(2026, 12, 4, 9),
          end: DateTime.utc(2026, 12, 4, 10),
        ),
        WeekendSessionWindow(
          name: '排位赛',
          start: DateTime.utc(2026, 12, 4, 13),
          end: DateTime.utc(2026, 12, 4, 14),
        ),
      ],
      backgroundImageUrls: const [
        'https://media.formula1.com/image/upload/2026/Practice/1.jpg',
        'https://media.formula1.com/image/upload/2026/Practice/2.jpg',
        'https://media.formula1.com/image/upload/2026/Practice/3.jpg',
        'https://media.formula1.com/image/upload/2026/Qualifying/4.jpg',
        'https://media.formula1.com/image/upload/2026/Qualifying/5.jpg',
        'https://media.formula1.com/image/upload/2026/Qualifying/6.jpg',
      ],
    );

    final practicePhotos = schedule.photosForLatestCompletedStage(
      DateTime.utc(2026, 12, 4, 11),
    );
    final qualifyingPhotos = schedule.photosForLatestCompletedStage(
      DateTime.utc(2026, 12, 4, 15),
    );

    expect(practicePhotos, hasLength(3));
    expect(practicePhotos.every((url) => url.contains('Practice')), isTrue);
    expect(qualifyingPhotos, hasLength(3));
    expect(qualifyingPhotos.every((url) => url.contains('Qualifying')), isTrue);
  });

  test('最近阶段没有专属照片时回退到同赛事其他照片', () {
    final schedule = OfficialWeekendSchedule(
      sourceUrl: 'https://www.formula1.com/en/racing/2026/test',
      sessions: [
        WeekendSessionWindow(
          name: '第一次练习',
          start: DateTime.utc(2026, 12, 4, 9),
          end: DateTime.utc(2026, 12, 4, 10),
        ),
      ],
      backgroundImageUrls: const [
        'https://media.formula1.com/image/upload/2026/Qualifying/1.jpg',
      ],
    );

    expect(
      schedule.photosForLatestCompletedStage(DateTime.utc(2026, 12, 4, 11)),
      const ['https://media.formula1.com/image/upload/2026/Qualifying/1.jpg'],
    );
  });

  test('倒计时始终使用 HH:MM:SS 并持续包含秒', () {
    expect(
      formatCountdownClock(const Duration(days: 1, hours: 2, minutes: 3)),
      '26:03:00',
    );
    expect(
      formatCountdownClock(const Duration(hours: 2, minutes: 3)),
      '02:03:00',
    );
    expect(
      formatCountdownClock(const Duration(minutes: 3, seconds: 9)),
      '00:03:09',
    );
    expect(formatCountdownClock(const Duration(seconds: 9)), '00:00:09');
    expect(countdownDayContext(const Duration(days: 1, hours: 2)), '1 天');
    expect(countdownDayContext(const Duration(hours: 20)), isEmpty);
  });

  testWidgets(
    '阶段进行中时首页卡片改为进行中并实时显示倒计时',
    (tester) => mockNetworkImagesFor(() async {
      var now = DateTime.now().toUtc();
      const photos = [
        'https://media.formula1.com/image/upload/2026/Practice/1.jpg',
        'https://media.formula1.com/image/upload/2026/Practice/2.jpg',
        'https://media.formula1.com/image/upload/2026/Practice/3.jpg',
      ];
      final repository = _FakeWeekendRepository(
        OfficialWeekendSchedule(
          sourceUrl:
              'https://www.formula1.com/en/racing/2026/united-arab-emirates',
          sessions: [
            WeekendSessionWindow(
              name: '第一次练习',
              start: now.subtract(const Duration(minutes: 10)),
              end: now.add(const Duration(minutes: 10)),
            ),
            WeekendSessionWindow(
              name: '排位赛',
              start: now.add(const Duration(days: 1)),
              end: now.add(const Duration(days: 1, hours: 1)),
            ),
          ],
          backgroundImageUrls: photos,
        ),
      );
      final race = buildTestSeason().races.last;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
          home: Scaffold(
            body: WeekendLiveSection(
              race: race,
              repository: repository,
              now: () => now,
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('进行中'), findsOneWidget);
      expect(find.text('第一次练习进行中'), findsOneWidget);
      expect(find.byKey(const Key('weekend-countdown')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('home-featured-race'))).height,
        176,
      );
      expect(
        tester.getSize(find.byKey(const Key('weekend-countdown'))).height,
        98,
      );
      expect(find.byKey(const Key('weekend-countdown-photo')), findsOneWidget);
      expect(
        tester
            .widgetList<NetworkMedia>(find.byType(NetworkMedia))
            .map((widget) => widget.url),
        contains(photos[0]),
      );
      final firstClock = tester
          .widget<Text>(find.byKey(const Key('weekend-countdown-seconds')))
          .data;
      expect(firstClock, matches(RegExp(r'^\d{2}$')));
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      final nextClock = tester
          .widget<Text>(find.byKey(const Key('weekend-countdown-seconds')))
          .data;
      expect(nextClock, isNot(firstClock));
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester
            .widgetList<NetworkMedia>(find.byType(NetworkMedia))
            .map((widget) => widget.url),
        contains(photos[1]),
      );
      expect(find.text('天'), findsOneWidget);
      expect(find.text('小时'), findsOneWidget);
      expect(find.text('分钟'), findsOneWidget);
      expect(find.text('秒'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A race that has started has no countdown left, so the card shows
      // the state instead of a row of zeros.
      final started = Race(
        round: race.round,
        name: race.name,
        circuit: race.circuit,
        circuitId: race.circuitId,
        location: race.location,
        country: race.country,
        latitude: race.latitude,
        longitude: race.longitude,
        start: now.subtract(const Duration(hours: 3)),
        hasExplicitTime: true,
        status: race.status,
        sessions: race.sessions,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
          home: Scaffold(
            body: RaceCountdownCard(race: started, now: () => now),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('race-countdown')), findsOneWidget);
      expect(find.byKey(const Key('race-countdown-days')), findsNothing);
      expect(find.byKey(const Key('race-countdown-hours')), findsNothing);
      expect(find.byKey(const Key('race-countdown-minutes')), findsNothing);
      expect(find.byKey(const Key('race-countdown-seconds')), findsNothing);
      expect(find.textContaining('已经开赛'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A weekend that is over has no countdown either.
      final finishedRepository = _FakeWeekendRepository(
        OfficialWeekendSchedule(
          sourceUrl:
              'https://www.formula1.com/en/racing/2026/united-arab-emirates',
          sessions: [
            WeekendSessionWindow(
              name: '正赛',
              start: now.subtract(const Duration(days: 2)),
              end: now.subtract(const Duration(hours: 47)),
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
          home: Scaffold(
            body: WeekendLiveSection(
              race: race,
              repository: finishedRepository,
              now: () => now,
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('weekend-countdown')), findsOneWidget);
      expect(find.byKey(const Key('weekend-countdown-days')), findsNothing);
      expect(find.byKey(const Key('weekend-countdown-hours')), findsNothing);
      expect(find.byKey(const Key('weekend-countdown-minutes')), findsNothing);
      expect(find.byKey(const Key('weekend-countdown-seconds')), findsNothing);
      expect(find.text('本站周末已结束'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    }),
  );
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
        name: '第二次练习',
        start: DateTime.utc(2026, 12, 4, 13),
        end: DateTime.utc(2026, 12, 4, 14),
      ),
      WeekendSessionWindow(
        name: '正赛',
        start: DateTime.utc(2026, 12, 6, 13),
        end: DateTime.utc(2026, 12, 6, 15),
      ),
    ],
  );
}

const _officialPage = '''
<html><head>
<link rel="preload" as="image" href="https://media.formula1.com/image/upload/t_16by9South/f_auto/q_auto/v1796391161/trackside-images/2026/F1_Grand_Prix_of_Abu_Dhabi___Practice/2308239258.jpg"/>
<script type="application/ld+json">
{
  "@context": "http://schema.org",
  "@type": "SportsEvent",
  "name": "FORMULA 1 ETIHAD AIRWAYS ABU DHABI GRAND PRIX 2026",
  "subEvent": [
    {"@type":"SportsEvent","name":"Practice 1 - Abu Dhabi Grand Prix","startDate":"2026-12-04T09:30:00.000Z","endDate":"2026-12-04T10:30:00.000Z"},
    {"@type":"SportsEvent","name":"Practice 2 - Abu Dhabi Grand Prix","startDate":"2026-12-04T13:00:00.000Z","endDate":"2026-12-04T14:00:00.000Z"},
    {"@type":"SportsEvent","name":"Practice 3 - Abu Dhabi Grand Prix","startDate":"2026-12-05T10:30:00.000Z","endDate":"2026-12-05T11:30:00.000Z"},
    {"@type":"SportsEvent","name":"Qualifying - Abu Dhabi Grand Prix","startDate":"2026-12-05T14:00:00.000Z","endDate":"2026-12-05T15:00:00.000Z"},
    {"@type":"SportsEvent","name":"Race - Abu Dhabi Grand Prix","startDate":"2026-12-06T13:00:00.000Z","endDate":"2026-12-06T15:00:00.000Z"}
  ]
}
</script>
</head><body></body></html>
''';
