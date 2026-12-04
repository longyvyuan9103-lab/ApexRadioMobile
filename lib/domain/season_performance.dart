class SeasonPerformanceEntry {
  const SeasonPerformanceEntry({
    required this.id,
    required this.name,
    required this.starts,
    required this.finishes,
    required this.dnfs,
    required this.podiums,
    required this.points,
  });

  final String id;
  final String name;
  final int starts;
  final int finishes;
  final int dnfs;
  final int podiums;
  final double points;
}

class SeasonPerformance {
  const SeasonPerformance({
    required this.season,
    required this.drivers,
    required this.teams,
    required this.fetchedAt,
  });

  final String season;
  final List<SeasonPerformanceEntry> drivers;
  final List<SeasonPerformanceEntry> teams;
  final DateTime fetchedAt;
}
