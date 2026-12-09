import 'package:apex_radio/data/network_status.dart';
import 'package:apex_radio/widgets/network_status_strip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The red sign of a device without a network.
///
/// The service decides on its own whether the device is offline, and the
/// sign is only shown when it is. The check itself is injected, so the
/// test never touches the network.
void main() {
  test('探测失败时设备被判定为离线，恢复后回到在线', () async {
    var reachable = false;
    final service = NetworkStatusService(
      probe: (host) async => reachable,
    );
    addTearDown(service.dispose);

    await service.check();
    expect(service.isOffline, isTrue);
    expect(service.reachability, NetworkReachability.offline);

    reachable = true;
    await service.check();
    expect(service.isOffline, isFalse);
    expect(service.isOnline, isTrue);
  });

  test('请求失败与请求成功会立即改变状态', () async {
    final service = NetworkStatusService(probe: (host) async => true);
    addTearDown(service.dispose);

    service.reportOffline();
    expect(service.isOffline, isTrue);

    service.reportOnline();
    expect(service.isOnline, isTrue);
  });

  testWidgets('断网时出现红色通栏，在线时不出现', (tester) async {
    final service = NetworkStatusService(probe: (host) async => false);
    addTearDown(service.dispose);
    await service.check();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NetworkStatusStrip(service: service, onCheckNetwork: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('network-offline-strip')), findsOneWidget);
    expect(find.text('网络连接失败'), findsOneWidget);
    expect(find.byKey(const Key('network-offline-check')), findsOneWidget);

    service.reportOnline();
    await tester.pump();

    expect(find.byKey(const Key('network-offline-strip')), findsNothing);
  });
}