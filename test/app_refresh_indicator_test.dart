import 'package:apex_radio/widgets/app_refresh_indicator.dart';
import 'package:apex_radio/widgets/app_scroll_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('下拉立即出现圆形指示器，松手达标才刷新', (tester) async {
    var refreshCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScrollView(
            onRefresh: () async => refreshCount++,
            child: const SizedBox(height: 1400, child: Text('刷新测试')),
          ),
        ),
      ),
    );

    final scrollView = find.byType(SingleChildScrollView);
    final center = tester.getCenter(scrollView);

    // A short pull answers the gesture at once, but does not refresh.
    final shortPull = await tester.startGesture(center);
    await shortPull.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(find.byKey(const Key('app-refresh-spinner')), findsOneWidget);
    await shortPull.up();
    await tester.pumpAndSettle();
    expect(refreshCount, 0);

    // A full pull refreshes and the circle leaves again.
    final fullPull = await tester.startGesture(center);
    await fullPull.moveBy(const Offset(0, 400));
    await fullPull.up();
    await tester.pumpAndSettle();
    expect(refreshCount, 1);
    expect(find.byKey(const Key('app-refresh-spinner')), findsNothing);
    expect(find.byType(AppRefreshIndicator), findsOneWidget);
  });
}
