import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

import 'support/fake_services.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('首页可联网刷新赛程和新闻，并使用固定滚动条与钳制物理', (tester) async {
    final races = FakeRaceRepository();
    final news = FakeNewsRepository();
    await pumpApp(tester, raceRepository: races, newsRepository: news);
    expect(races.callCount, 1);
    expect(news.callCount, 1);
    expect(find.text('中文：Test paddock news'), findsOneWidget);
    expect(find.byType(Scrollbar), findsWidgets);

    final scrollView = tester.widget<CustomScrollView>(
      find.byType(CustomScrollView).first,
    );
    expect(scrollView.physics, isA<ClampingScrollPhysics>());

    await tester.tap(find.byKey(const Key('home-refresh')));
    await tester.pumpAndSettle();
    expect(races.callCount, 2);
    expect(news.callCount, 2);
  });

  testWidgets(
    '车手与车队排名均可进入独立详情页',
    (tester) => mockNetworkImagesFor(() async {
      await pumpApp(tester);
      await tester.tap(find.text('排名'));
      await tester.pumpAndSettle();

      expect(find.text('2026 赛季积分榜'), findsOneWidget);
      expect(
        find.byKey(const Key('driver-standing-antonelli')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('driver-standing-antonelli')));
      await tester.pumpAndSettle();
      expect(find.text('Andrea Kimi Antonelli'), findsWidgets);
      expect(find.text('#12'), findsOneWidget);
      expect(find.text('427'), findsOneWidget);
      expect(find.text('分站冠军'), findsOneWidget);
      expect(
        find.text('Mercedes-AMG PETRONAS Formula One Team'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('车队排名'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('team-standing-mercedes')), findsOneWidget);
      await tester.tap(find.byKey(const Key('team-standing-mercedes')));
      await tester.pumpAndSettle();
      expect(find.text('梅赛德斯'), findsWidgets);
      expect(
        find.text('Mercedes-AMG PETRONAS Formula One Team'),
        findsOneWidget,
      );
      expect(find.text('709'), findsOneWidget);
      expect(find.text('当前正式车手'), findsWidgets);
      expect(find.text('Andrea Kimi Antonelli'), findsOneWidget);
      expect(find.text('George Russell'), findsOneWidget);
    }),
  );

  testWidgets('赛道详情展示轮廓、坐标和官方技术参数', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('待赛'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('阿布扎比大奖赛'));
    await tester.pumpAndSettle();
    expect(find.text('Formula 1 官方彩色赛道图 · 弯角与区域以原图标识为准'), findsOneWidget);
    expect(find.byKey(const Key('circuit-race-lap-record')), findsOneWidget);
    expect(find.text('5.281 km'), findsOneWidget);
    expect(find.text('58 圈'), findsOneWidget);
    expect(find.text('306.188 km'), findsOneWidget);
    expect(find.text('24.46720°, 54.60310°'), findsOneWidget);
    expect(find.text('大奖赛周末阶段'), findsOneWidget);
  });

  test('当前赛历 23 条赛道均有官方参数与本地轮廓清单', () {
    const ids = {
      'albert_park',
      'shanghai',
      'suzuka',
      'miami',
      'villeneuve',
      'monaco',
      'catalunya',
      'red_bull_ring',
      'silverstone',
      'spa',
      'hungaroring',
      'zandvoort',
      'monza',
      'madring',
      'baku',
      'sepang',
      'marina_bay',
      'americas',
      'rodriguez',
      'interlagos',
      'vegas',
      'losail',
      'yas_marina',
    };
    for (final id in ids) {
      final facts = circuitFactsFor(id);
      expect(facts, isNotNull, reason: id);
      expect(facts!.lengthKm, greaterThan(0));
      expect(facts.laps, greaterThan(0));
      expect(facts.raceDistanceKm, greaterThan(0));
      expect(facts.officialUrl, startsWith('https://www.formula1.com/'));
    }
    expect(circuitFactsFor('unknown'), isNull);
  });
}

/// Finder marker without importing the HomePage implementation's private types.
class HomePageScrollMarker extends StatelessWidget {
  const HomePageScrollMarker({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
