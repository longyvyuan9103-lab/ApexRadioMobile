import 'package:apex_radio/data/race_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';
import 'support/test_app.dart';

Future<void> openTranscriptDemo(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.graphic_eq_outlined));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('media-open-demo')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('首页顶部展示赛道赛程卡且新闻标题摘要中文化', (tester) async {
    await pumpApp(tester);

    expect(find.byKey(const Key('home-title')), findsOneWidget);
    expect(find.byKey(const Key('home-featured-race')), findsOneWidget);
    expect(find.byKey(const Key('featured-race-photo')), findsOneWidget);
    expect(find.text('近期大奖赛'), findsNothing);
    expect(find.text('在线数据'), findsOneWidget);
    expect(find.text('大奖赛周末'), findsOneWidget);
    expect(find.text('F1 围场新闻'), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('中文：Test paddock news'), findsOneWidget);
    expect(
      find.text('中文：A real RSS summary returned by the fake repository.'),
      findsOneWidget,
    );
    // The English original stays readable next to the Chinese copy.
    expect(find.text('Test paddock news'), findsOneWidget);
    expect(find.text('最新 TR · 示例'), findsNothing);
  });

  testWidgets('真实赛程支持筛选并打开比赛详情', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();
    expect(find.text('2026 赛季'), findsOneWidget);
    expect(find.textContaining('Jolpica F1 · 2 场'), findsOneWidget);
    expect(find.byKey(const Key('race-list')), findsOneWidget);

    await tester.tap(find.text('待赛'));
    await tester.pumpAndSettle();
    expect(find.text('澳大利亚大奖赛'), findsNothing);
    expect(find.textContaining('阿布扎比大奖赛', findRichText: true), findsOneWidget);

    await tester.tap(find.textContaining('阿布扎比大奖赛', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('大奖赛周末阶段'), findsOneWidget);
    expect(find.text('第二次练习'), findsOneWidget);
    expect(find.textContaining('赛程与赛道经纬度：Jolpica F1'), findsOneWidget);
  });

  testWidgets('赛程卡压缩高度并显示细化后的真实赛道轮廓', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();

    final firstRace = find.byKey(const Key('schedule-race-1'));
    expect(firstRace, findsOneWidget);
    expect(tester.getSize(firstRace).height, lessThanOrEqualTo(100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('网络失败显示错误，重试后恢复真实赛程', (tester) async {
    final repository = FakeRaceRepository(
      error: const RaceDataException('测试网络不可用'),
    );
    await pumpApp(tester, repository: repository);

    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();
    expect(find.text('暂时无法获取赛事数据'), findsOneWidget);
    expect(find.text('测试网络不可用'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.byKey(const Key('schedule-retry')));
    await tester.pumpAndSettle();

    expect(find.text('2026 赛季'), findsOneWidget);
    expect(repository.callCount, 2);
  });

  testWidgets('选择本地视频后显示文件信息和待处理状态', (tester) async {
    final picker = FakeMediaPicker(result: buildPickedMedia());
    await pumpApp(tester, mediaPicker: picker);

    await tester.tap(find.byIcon(Icons.graphic_eq_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('media-import')));
    await tester.pumpAndSettle();

    expect(find.text('abu-dhabi-race.mp4'), findsOneWidget);
    expect(find.text('MP4 · 12.0 MB'), findsOneWidget);
    expect(find.text('已选择 · 等待音频处理'), findsOneWidget);
    expect(picker.callCount, 1);
  });

  testWidgets('取消文件选择会保留空列表并给出反馈', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.graphic_eq_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('media-import')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('media-import-cancelled')), findsOneWidget);
    expect(find.text('尚未导入视频'), findsOneWidget);
  });

  testWidgets('文件读取失败显示错误且不生成导入项目', (tester) async {
    final picker = FakeMediaPicker(error: StateError('unavailable'));
    await pumpApp(tester, mediaPicker: picker);

    await tester.tap(find.byIcon(Icons.graphic_eq_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('media-import')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('media-import-error')), findsOneWidget);
    expect(find.text('尚未导入视频'), findsOneWidget);
  });

  testWidgets('TR 工作台可以进入时间轴演示', (tester) async {
    await pumpApp(tester);
    await openTranscriptDemo(tester);

    expect(find.text('无线电消息'), findsOneWidget);
    expect(find.byKey(const Key('transcript-slider')), findsOneWidget);
    expect(find.text('进站进站。我们切换到 B 计划。'), findsWidgets);
  });

  testWidgets('双语模式与消息选择会同步更新预览', (tester) async {
    await pumpApp(tester);
    await openTranscriptDemo(tester);

    await tester.tap(find.text('译文'));
    await tester.pumpAndSettle();
    expect(find.text('Box box. We are switching to plan B.'), findsNothing);

    final lastMessage = find.byKey(const Key('transcript-message-75'));
    await tester.ensureVisible(lastMessage);
    await tester.pumpAndSettle();
    await tester.tap(lastMessage);
    await tester.pumpAndSettle();
    expect(find.text('身后车手差距为 2.4 秒。'), findsNWidgets(2));

    await tester.ensureVisible(find.text('对照'));
    await tester.tap(find.text('对照'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Gap behind is two point four seconds.'),
      findsNWidgets(2),
    );
  });

  testWidgets('TR 演示可以播放和暂停', (tester) async {
    await pumpApp(tester);
    await openTranscriptDemo(tester);

    await tester.tap(find.byKey(const Key('transcript-play')));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('transcript-play')));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  testWidgets('窄屏下真实数据、导入页面与 TR 演示均无布局异常', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picker = FakeMediaPicker(result: buildPickedMedia());

    await pumpApp(tester, mediaPicker: picker);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.graphic_eq_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('media-import')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('media-open-demo')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
