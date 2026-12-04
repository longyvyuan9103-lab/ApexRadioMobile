import '../../domain/archive.dart';
import '../../domain/session_result.dart';

abstract final class F1dbArchiveMapper {
  static ArchiveSeason season(Map<String, Object?> row) {
    return ArchiveSeason(
      year: (row['year'] as num).toInt(),
      raceCount: (row['race_count'] as num).toInt(),
      driverChampion: _champion(
        row['driver_champion_id'],
        row['driver_champion'],
        row['driver_points'],
      ),
      constructorChampion: _champion(
        row['constructor_champion_id'],
        row['constructor_champion'],
        row['constructor_points'],
      ),
    );
  }

  static ArchiveChampion? _champion(Object? id, Object? name, Object? points) {
    if (name is! String || name.isEmpty || points is! num) return null;
    return ArchiveChampion(
      id: id as String? ?? '',
      name: name,
      points: points.toDouble(),
    );
  }

  static ArchiveRace race(Map<String, Object?> row) {
    return ArchiveRace(
      id: (row['id'] as num).toInt(),
      year: (row['year'] as num).toInt(),
      round: (row['round'] as num).toInt(),
      date: row['date'] as String? ?? '',
      grandPrixName: row['grand_prix'] as String? ?? '',
      officialName: row['official_name'] as String? ?? '',
      circuitName: row['circuit'] as String? ?? '',
      courseLengthKm: (row['course_length'] as num?)?.toDouble() ?? 0,
      laps: (row['laps'] as num?)?.toInt() ?? 0,
      distanceKm: (row['distance'] as num?)?.toDouble() ?? 0,
      time: row['time'] as String? ?? '',
      qualifyingDate: row['qualifying_date'] as String? ?? '',
      qualifyingTime: row['qualifying_time'] as String? ?? '',
      circuitId: row['circuit_id'] as String? ?? '',
      circuitLayoutId: row['circuit_layout_id'] as String? ?? '',
      placeName: row['place_name'] as String? ?? '',
      countryName: row['country'] as String? ?? '',
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      turns: (row['turns'] as num?)?.toInt(),
    );
  }

  static SessionResultEntry raceResult(Map<String, Object?> row) {
    final positionNumber = (row['position_number'] as num?)?.toInt();
    final positionText = row['position_text'] as String? ?? '';
    final raceTime = row['race_time'] as String?;
    final retired = row['race_reason_retired'] as String?;
    return SessionResultEntry(
      position: positionNumber ?? int.tryParse(positionText) ?? 0,
      positionLabel: positionText.isEmpty ? '—' : positionText,
      driverId: row['driver_id'] as String? ?? '',
      driverName: row['full_name'] as String? ?? '',
      driverCode: row['abbreviation'] as String? ?? '',
      number: row['driver_number'] as String? ?? '',
      teamName: row['constructor'] as String? ?? '',
      constructorId: row['constructor_id'] as String? ?? '',
      grid: (row['race_grid_position_number'] as num?)?.toInt(),
      points: (row['race_points'] as num?)?.toDouble(),
      laps: (row['race_laps'] as num?)?.toInt(),
      status: retired ?? (raceTime == null ? '' : 'Finished'),
      totalTimeMillis: (row['race_time_millis'] as num?)?.toInt(),
      totalTimeLabel: raceTime ?? retired ?? '',
      gapToLeaderLabel: row['race_gap'] as String? ?? '',
      fastestLapLabel: row['fastest_lap_time'] as String? ?? '',
      fastestLapNumber: (row['fastest_lap_lap'] as num?)?.toInt(),
    );
  }

  static SessionResultEntry qualifyingResult(Map<String, Object?> row) {
    final positionNumber = (row['position_number'] as num?)?.toInt();
    final positionText = row['position_text'] as String? ?? '';
    return SessionResultEntry(
      position: positionNumber ?? int.tryParse(positionText) ?? 0,
      positionLabel: positionText.isEmpty ? '—' : positionText,
      driverId: row['driver_id'] as String? ?? '',
      driverName: row['full_name'] as String? ?? '',
      driverCode: row['abbreviation'] as String? ?? '',
      number: row['driver_number'] as String? ?? '',
      teamName: row['constructor'] as String? ?? '',
      constructorId: row['constructor_id'] as String? ?? '',
      laps: (row['qualifying_laps'] as num?)?.toInt(),
      gapToLeaderLabel: row['qualifying_gap'] as String? ?? '',
      q1: row['qualifying_q1'] as String? ?? '',
      q2: row['qualifying_q2'] as String? ?? '',
      q3: row['qualifying_q3'] as String? ?? '',
    );
  }
}
