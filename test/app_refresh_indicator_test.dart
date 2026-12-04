import 'package:apex_radio/widgets/app_refresh_indicator.dart';
import 'package:apex_radio/widgets/app_scroll_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('下拉达到明确阈值才刷新', (tester) async {
    var refreshCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScrollView(
            onRefresh: () async => refreshCount++,
            child: const SizedBox(height: 1400, child: Text('刷新阈值测试')),
          ),
        ),
      ),
    );

    final scrollView = find.byType(SingleChildScrollView);
    await tester.drag(scrollView, const Offset(0, 100));
    await tester.pump();
    expect(refreshCount, 0);

    await tester.drag(scrollView, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshCount, 1);
    expect(appRefreshTriggerDistance, 240);
    expect(find.byType(AppRefreshIndicator), findsOneWidget);
  });
}
