import 'package:apex_radio/widgets/app_scroll_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('接近底部只加载一次并可返回顶部', (tester) async {
    var loadMoreCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScrollView(
            onLoadMore: () async {
              loadMoreCalls++;
              await Future<void>.delayed(const Duration(milliseconds: 100));
            },
            child: const SizedBox(height: 2200, width: double.infinity),
          ),
        ),
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -1800),
    );
    await tester.pump();
    expect(loadMoreCalls, 1);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(loadMoreCalls, 1);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('back-to-top')), findsOneWidget);
    await tester.tap(find.byKey(const Key('back-to-top')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('back-to-top')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('长新闻列表只构建可见区域附近的项目', (tester) async {
    final builtIndexes = <int>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScrollView(
            slivers: [
              SliverList.builder(
                itemCount: 100,
                itemBuilder: (context, index) {
                  builtIndexes.add(index);
                  return SizedBox(height: 80, child: Text('新闻 $index'));
                },
              ),
            ],
          ),
        ),
      ),
    );

    expect(builtIndexes, isNotEmpty);
    expect(builtIndexes.length, lessThan(30));
    expect(builtIndexes, isNot(contains(99)));
    expect(find.text('新闻 99'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
