import 'package:apex_radio/data/media_library_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_services.dart';

void main() {
  test('选择文件后记录真实名称、大小和来源引用', () async {
    final picker = FakeMediaPicker(result: buildPickedMedia());
    final controller = MediaLibraryController(picker);
    addTearDown(controller.dispose);

    await controller.importVideo();

    expect(controller.status, MediaImportStatus.ready);
    expect(controller.items, hasLength(1));
    expect(controller.items.single.name, 'abu-dhabi-race.mp4');
    expect(controller.items.single.sizeLabel, '12.0 MB');
    expect(controller.items.single.sourceUri.scheme, 'content');
  });

  test('取消选择不会清除已导入项目', () async {
    final picker = FakeMediaPicker(result: buildPickedMedia());
    final controller = MediaLibraryController(picker);
    addTearDown(controller.dispose);
    await controller.importVideo();

    picker.result = null;
    await controller.importVideo();

    expect(controller.status, MediaImportStatus.ready);
    expect(controller.items, hasLength(1));
    expect(picker.callCount, 2);
  });

  test('读取失败时显示错误且不伪造导入结果', () async {
    final picker = FakeMediaPicker(error: StateError('unavailable'));
    final controller = MediaLibraryController(picker);
    addTearDown(controller.dispose);

    await controller.importVideo();

    expect(controller.status, MediaImportStatus.error);
    expect(controller.errorMessage, contains('无法读取'));
    expect(controller.items, isEmpty);
  });

  test('重复导入同一来源时更新项目而不重复添加', () async {
    final picker = FakeMediaPicker(result: buildPickedMedia());
    final controller = MediaLibraryController(picker);
    addTearDown(controller.dispose);

    await controller.importVideo();
    await controller.importVideo();

    expect(controller.items, hasLength(1));
  });
}
