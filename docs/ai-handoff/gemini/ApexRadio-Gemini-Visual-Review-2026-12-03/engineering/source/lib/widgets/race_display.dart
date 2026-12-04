import '../domain/race.dart';

String raceChineseName(String raceName) => _chineseNames[raceName] ?? '';

String raceDisplayName(Race race) {
  final chinese = raceChineseName(race.name);
  return chinese.isEmpty ? race.name : chinese;
}

const _chineseNames = <String, String>{
  'Australian Grand Prix': '澳大利亚大奖赛',
  'Chinese Grand Prix': '中国大奖赛',
  'Japanese Grand Prix': '日本大奖赛',
  'Miami Grand Prix': '迈阿密大奖赛',
  'Canadian Grand Prix': '加拿大大奖赛',
  'Monaco Grand Prix': '摩纳哥大奖赛',
  'Barcelona Grand Prix': '巴塞罗那大奖赛',
  'Austrian Grand Prix': '奥地利大奖赛',
  'British Grand Prix': '英国大奖赛',
  'Belgian Grand Prix': '比利时大奖赛',
  'Hungarian Grand Prix': '匈牙利大奖赛',
  'Dutch Grand Prix': '荷兰大奖赛',
  'Italian Grand Prix': '意大利大奖赛',
  'Spanish Grand Prix': '西班牙大奖赛',
  'Emilia Romagna Grand Prix': '艾米利亚-罗马涅大奖赛',
  'Azerbaijan Grand Prix': '阿塞拜疆大奖赛',
  'Bahrain Grand Prix': '巴林大奖赛',
  'Bahrain Grand Prix in Malaysia': '巴林大奖赛',
  'Saudi Arabian Grand Prix': '沙特阿拉伯大奖赛',
  'Singapore Grand Prix': '新加坡大奖赛',
  'United States Grand Prix': '美国大奖赛',
  'Mexico City Grand Prix': '墨西哥城大奖赛',
  'Brazilian Grand Prix': '巴西大奖赛',
  'São Paulo Grand Prix': '圣保罗大奖赛',
  'Las Vegas Grand Prix': '拉斯维加斯大奖赛',
  'Qatar Grand Prix': '卡塔尔大奖赛',
  'Abu Dhabi Grand Prix': '阿布扎比大奖赛',
  'European Grand Prix': '欧洲大奖赛',
  'German Grand Prix': '德国大奖赛',
  'French Grand Prix': '法国大奖赛',
  'Portuguese Grand Prix': '葡萄牙大奖赛',
  'Turkish Grand Prix': '土耳其大奖赛',
};
