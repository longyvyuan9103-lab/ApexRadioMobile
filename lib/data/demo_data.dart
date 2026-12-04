class RadioMessage {
  const RadioMessage({
    required this.driver,
    required this.team,
    required this.position,
    required this.timeLabel,
    required this.original,
    required this.translation,
  });

  final String driver;
  final String team;
  final double position;
  final String timeLabel;
  final String original;
  final String translation;
}

const demoRadioMessages = <RadioMessage>[
  RadioMessage(
    driver: 'L. Norris',
    team: 'McLaren',
    position: 0,
    timeLabel: '00:00',
    original: 'Box box. We are switching to plan B.',
    translation: '进站进站。我们切换到 B 计划。',
  ),
  RadioMessage(
    driver: 'Race Engineer',
    team: 'McLaren',
    position: 25,
    timeLabel: '00:25',
    original: 'Tyres are in a good window. Keep this pace.',
    translation: '轮胎状态很好，保持现在的节奏。',
  ),
  RadioMessage(
    driver: 'M. Verstappen',
    team: 'Red Bull',
    position: 50,
    timeLabel: '00:50',
    original: 'The car is sliding a lot in the final sector.',
    translation: '赛车在最后一个赛段滑动得很厉害。',
  ),
  RadioMessage(
    driver: 'Race Engineer',
    team: 'Red Bull',
    position: 75,
    timeLabel: '01:15',
    original: 'Gap behind is two point four seconds.',
    translation: '身后车手差距为 2.4 秒。',
  ),
];
