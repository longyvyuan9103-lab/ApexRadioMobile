import 'package:apex_radio/widgets/race_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('阿布扎比正赛同时显示赛道当地时间和北京时间', () {
    final start = DateTime.utc(2026, 12, 6, 13);
    expect(circuitTimeLabel(start, 'yas_marina'), '12月6日 17:00 · UTC+04:00');
    expect(
      circuitTimeLabel(start, 'yas_marina', includeOffset: false),
      '12月6日 17:00',
    );
    expect(beijingTimeLabel(start), '12月6日 21:00');
  });

  test('欧洲夏令时按比赛日期换算而不是固定 UTC 偏移', () {
    final summer = DateTime.utc(2026, 7, 5, 12);
    final winter = DateTime.utc(2026, 12, 6, 12);
    expect(circuitTimeLabel(summer, 'silverstone'), '7月5日 13:00 · UTC+01:00');
    expect(circuitTimeLabel(winter, 'silverstone'), '12月6日 12:00 · UTC+00:00');
  });

  test('未知赛道不猜时区，缺少明确时间时保留日期', () {
    final start = DateTime.utc(2026, 12, 6, 13);
    expect(circuitTimeLabel(start, 'unknown'), '赛道时区待核验');
    expect(
      circuitTimeLabel(start, 'yas_marina', hasExplicitTime: false),
      '12月6日',
    );
  });
}
