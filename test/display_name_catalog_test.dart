import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:apex_radio/data/driver_catalog.dart';
import 'package:apex_radio/data/f1_media_catalog.dart';
import 'package:apex_radio/data/team_colors.dart';
import 'package:apex_radio/data/team_catalog.dart';
import 'package:apex_radio/widgets/race_display.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  test('成绩表只在已核实的赛季与车队组合使用官方头像', () {
    final portrait = F1MediaCatalog.driverImageForResult(
      season: '2024',
      driverCode: 'NOR',
      constructorId: 'mclaren',
    );
    expect(
      portrait,
      contains(
        '/common/f1/2024/mclaren/lannor01/2024mclarenlannor01right.webp',
      ),
    );
    expect(
      F1MediaCatalog.driverImageForResult(
        season: '2024',
        driverCode: 'ZZZ',
        constructorId: 'alpine',
      ),
      isNull,
    );
    expect(
      F1MediaCatalog.driverImageForResult(
        season: '2024',
        driverCode: 'HUL',
        constructorId: 'haas',
      ),
      contains('/2024/haas/nichul01/2024haasnichul01right.webp'),
    );
  });

  test('车队色兼容连字符、下划线和历史车队名称', () {
    expect(teamColorFor(constructorId: 'red-bull'), const Color(0xFF3671C6));
    expect(teamColorFor(constructorId: 'red_bull'), const Color(0xFF3671C6));
    expect(
      teamColorFor(constructorId: 'unknown', teamName: 'Scuderia Ferrari'),
      const Color(0xFFE8002D),
    );
  });

  test('2024 阿布扎比排位赛全部车手都有真实官方头像', () {
    const entries = {
      'NOR': 'mclaren',
      'PIA': 'mclaren',
      'SAI': 'ferrari',
      'HUL': 'haas',
      'VER': 'red-bull',
      'GAS': 'alpine',
      'RUS': 'mercedes',
      'ALO': 'aston-martin',
      'BOT': 'kick-sauber',
      'PER': 'red-bull',
      'TSU': 'rb',
      'LAW': 'rb',
      'STR': 'aston-martin',
      'LEC': 'ferrari',
      'MAG': 'haas',
      'ALB': 'williams',
      'ZHO': 'kick-sauber',
      'HAM': 'mercedes',
      'COL': 'williams',
      'DOO': 'alpine',
    };
    for (final entry in entries.entries) {
      expect(
        F1MediaCatalog.driverImageForResult(
          season: '2024',
          driverCode: entry.key,
          constructorId: entry.value,
        ),
        startsWith('https://media.formula1.com/'),
        reason: entry.key,
      );
    }
  });

  test('2025 赛季参赛车手均有已核实的真实官方头像', () {
    const entries = {
      'ALO': 'aston-martin',
      'STR': 'aston-martin',
      'LEC': 'ferrari',
      'HAM': 'ferrari',
      'OCO': 'haas',
      'BEA': 'haas',
      'BOR': 'kick-sauber',
      'HUL': 'kick-sauber',
      'NOR': 'mclaren',
      'PIA': 'mclaren',
      'RUS': 'mercedes',
      'ANT': 'mercedes',
      'HAD': 'racing-bulls',
      'LAW': 'racing-bulls',
      'TSU': 'red-bull',
      'VER': 'red-bull',
      'ALB': 'williams',
      'SAI': 'williams',
      'DOO': 'alpine',
      'COL': 'alpine',
    };
    for (final entry in entries.entries) {
      expect(
        F1MediaCatalog.driverImageForResult(
          season: '2025',
          driverCode: entry.key,
          constructorId: entry.value,
        ),
        contains('/common/f1/2025/'),
        reason: entry.key,
      );
    }
  });

  test('2026 赛历中的全部参赛车手均有真实官方头像', () {
    const entries = {
      'COL': 'alpine',
      'GAS': 'alpine',
      'ALO': 'aston-martin',
      'STR': 'aston-martin',
      'BOR': 'audi',
      'HUL': 'audi',
      'BOT': 'cadillac',
      'PER': 'cadillac',
      'HAM': 'ferrari',
      'LEC': 'ferrari',
      'BEA': 'haas',
      'CAM': 'haas',
      'OCO': 'haas',
      'HIR': 'haas',
      'NOR': 'mclaren',
      'PIA': 'mclaren',
      'ANT': 'mercedes',
      'RUS': 'mercedes',
      'LAW': 'racing-bulls',
      'LIN': 'racing-bulls',
      'TSU': 'racing-bulls',
      'HAD': 'red-bull',
      'VER': 'red-bull',
      'ALB': 'williams',
      'SAI': 'williams',
    };
    for (final entry in entries.entries) {
      expect(
        F1MediaCatalog.driverImageForResult(
          season: '2026',
          driverCode: entry.key,
          constructorId: entry.value,
        ),
        startsWith('https://media.formula1.com/'),
        reason: entry.key,
      );
    }
  });
}
