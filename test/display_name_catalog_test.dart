import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:apex_radio/data/driver_catalog.dart';
import 'package:apex_radio/data/team_catalog.dart';
import 'package:apex_radio/widgets/race_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('车手与车队目录兼容 Jolpica 连字符和 F1DB 下划线 ID', () {
    expect(driverChineseName('max-verstappen'), '马克斯·维斯塔潘');
    expect(driverChineseName('max_verstappen'), '马克斯·维斯塔潘');
    expect(driverChineseName('lando-norris'), '兰多·诺里斯');
    expect(driverChineseName('kimi-antonelli'), '安德烈亚·基米·安东内利');
    expect(driverChineseName('carlos-sainz-jr'), '卡洛斯·塞恩斯');
    expect(driverChineseName('guanyu-zhou'), '周冠宇');
    expect(teamChineseName('red-bull'), '红牛车队');
    expect(teamChineseName('red_bull'), '红牛车队');
    expect(teamChineseName('kick-sauber'), '索伯车队');
  });

  test('赛道和赛事使用已核对的中文名称', () {
    expect(circuitChineseName('Yas Marina Circuit'), '亚斯码头赛道');
    expect(raceChineseName('Abu Dhabi Grand Prix'), '阿布扎比大奖赛');
    expect(raceChineseName('São Paulo Grand Prix'), '圣保罗大奖赛');
  });

  test('未知历史名称保留英文而不猜翻', () {
    expect(driverChineseName('unknown-driver'), isEmpty);
    expect(teamChineseName('unknown-team'), isEmpty);
    expect(circuitChineseName('Unknown Circuit'), isEmpty);
    expect(raceChineseName('Unknown Grand Prix'), isEmpty);
  });
}
