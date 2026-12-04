import 'package:apex_radio/theme/apex_theme.dart';
import 'package:apex_radio/widgets/data_states.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('统一错误面板显示语义、信息和重试入口', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildApexTheme(),
        home: Scaffold(
          body: DataStatePanel(
            tone: DataStateTone.danger,
            title: '加载失败',
            message: '没有伪造数据。',
            icon: Icons.cloud_off_rounded,
            actionLabel: '重试',
            actionKey: const Key('state-retry'),
            onAction: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('加载失败'), findsOneWidget);
    expect(find.text('没有伪造数据。'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    await tester.tap(find.byKey(const Key('state-retry')));
    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧数据横幅保留重试入口且不占据整页', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildApexTheme(),
        home: Scaffold(
          body: DataStateBanner(
            title: '刷新失败，正在显示上次内容',
            message: '旧内容仍可阅读。',
            icon: Icons.cloud_off_rounded,
            actionLabel: '重试',
            actionKey: const Key('banner-retry'),
            onAction: () {},
          ),
        ),
      ),
    );

    expect(find.text('刷新失败，正在显示上次内容'), findsOneWidget);
    expect(find.text('旧内容仍可阅读。'), findsOneWidget);
    expect(find.byKey(const Key('banner-retry')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
