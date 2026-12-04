import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_services.dart';

void main() {
  test('赛程加载成功后进入 ready 并保留数据', () async {
    final repository = FakeRaceRepository();
    final controller = ScheduleController(repository);
    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.status, ScheduleLoadStatus.ready);
    expect(controller.data?.season, '2026');
    expect(controller.data?.nextRace?.round, 23);
    expect(repository.callCount, 1);
  });

  test('非强制加载复用数据，手动刷新会重新请求', () async {
    final repository = FakeRaceRepository();
    final controller = ScheduleController(repository);
    addTearDown(controller.dispose);

    await controller.load();
    await controller.load();
    expect(repository.callCount, 1);

    await controller.refresh();
    expect(repository.callCount, 2);
  });

  test('服务异常进入 error 并提供可重试信息', () async {
    final repository = FakeRaceRepository(
      error: const RaceDataException('网络不可用'),
    );
    final controller = ScheduleController(repository);
    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.status, ScheduleLoadStatus.error);
    expect(controller.errorMessage, '网络不可用');
    expect(controller.data, isNull);

    repository.error = null;
    await controller.refresh();
    expect(controller.status, ScheduleLoadStatus.ready);
    expect(repository.callCount, 2);
  });
}
