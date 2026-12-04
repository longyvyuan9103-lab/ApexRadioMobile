import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../domain/archive.dart';
import '../../domain/session_result.dart';
import '../race_result_repository.dart';
import 'f1db_asset_installer.dart';
import 'f1db_download_repository.dart';
import 'f1db_archive_mapper.dart';

abstract interface class ArchiveRepository implements RaceResultRepository {
  Future<F1dbDownloadResult> prepare({bool forceDownload = false});

  Future<List<ArchiveSeason>> seasons();

  Future<List<ArchiveRace>> races(int year);

  Future<void> close();
}

class F1dbArchiveRepository implements ArchiveRepository {
  F1dbArchiveRepository({F1dbDownloadRunner? downloader})
    : _downloader = downloader ?? F1dbDownloadRepository();

  static const sourceName = 'F1DB v2026.22.0';

  final F1dbDownloadRunner _downloader;
  Database? _database;
  int _generation = 0;

  @override
  Future<F1dbDownloadResult> prepare({bool forceDownload = false}) async {
    final generation = ++_generation;
    await _closeDatabase();
    final download = await _downloader.update(forceDownload: forceDownload);
    if (generation != _generation) return download;

    final database = await openDatabase(
      download.path,
      readOnly: true,
      singleInstance: true,
    );
    if (generation != _generation) {
      await database.close();
      return download;
    }
    try {
      await database.execute('PRAGMA query_only = ON');
      final integrity = await database.rawQuery('PRAGMA integrity_check');
      if (integrity.length != 1 || integrity.single.values.single != 'ok') {
        throw const F1dbPocException('历年数据库完整性检查失败');
      }
      _database = database;
      return download;
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  Database get _ready {
    final database = _database;
    if (database == null || !database.isOpen) {
      throw const F1dbPocException('请先准备历年数据');
    }
    return database;
  }

  @override
  Future<List<ArchiveSeason>> seasons() async {
    final rows = await _ready.rawQuery('''
      SELECT
        s.year,
        (SELECT COUNT(*) FROM race r WHERE r.year = s.year) AS race_count,
        (SELECT ds.driver_id FROM season_driver_standing ds
          WHERE ds.year = s.year ORDER BY ds.position_display_order LIMIT 1)
          AS driver_champion_id,
        (SELECT d.full_name FROM season_driver_standing ds
          JOIN driver d ON d.id = ds.driver_id
          WHERE ds.year = s.year ORDER BY ds.position_display_order LIMIT 1)
          AS driver_champion,
        (SELECT ds.points FROM season_driver_standing ds
          WHERE ds.year = s.year ORDER BY ds.position_display_order LIMIT 1)
          AS driver_points,
        (SELECT cs.constructor_id FROM season_constructor_standing cs
          WHERE cs.year = s.year ORDER BY cs.position_display_order LIMIT 1)
          AS constructor_champion_id,
        (SELECT c.full_name FROM season_constructor_standing cs
          JOIN constructor c ON c.id = cs.constructor_id
          WHERE cs.year = s.year ORDER BY cs.position_display_order LIMIT 1)
          AS constructor_champion,
        (SELECT cs.points FROM season_constructor_standing cs
          WHERE cs.year = s.year ORDER BY cs.position_display_order LIMIT 1)
          AS constructor_points
      FROM season s
      ORDER BY s.year DESC
    ''');
    return rows.map(F1dbArchiveMapper.season).toList(growable: false);
  }

  @override
  Future<List<ArchiveRace>> races(int year) async {
    final rows = await _ready.rawQuery(
      '''
      SELECT
        r.id, r.year, r.round, r.date, r.time,
        r.qualifying_date, r.qualifying_time, r.circuit_id,
        r.circuit_layout_id,
        r.official_name,
        gp.full_name AS grand_prix,
        c.full_name AS circuit,
        c.place_name, co.name AS country,
        c.latitude, c.longitude, c.turns,
        r.course_length, r.laps, r.distance
      FROM race r
      JOIN grand_prix gp ON gp.id = r.grand_prix_id
      JOIN circuit c ON c.id = r.circuit_id
      JOIN country co ON co.id = c.country_id
      WHERE r.year = ?
      ORDER BY r.round
    ''',
      [year],
    );
    return rows.map(F1dbArchiveMapper.race).toList(growable: false);
  }

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    if (type != SessionResultType.race &&
        type != SessionResultType.qualifying) {
      throw const F1dbPocException('当前历年模块仅提供正赛和排位赛成绩');
    }
    final year = int.tryParse(season);
    if (year == null) {
      throw const F1dbPocException('历年赛季编号无效');
    }
    final raceRows = await _ready.rawQuery(
      'SELECT gp.full_name AS name FROM race r '
      'JOIN grand_prix gp ON gp.id = r.grand_prix_id '
      'WHERE r.year = ? AND r.round = ? LIMIT 1',
      [year, round],
    );
    if (raceRows.isEmpty) {
      throw const F1dbPocException('历年数据库中没有这场分站');
    }
    final entries = switch (type) {
      SessionResultType.race => await _raceEntries(year, round),
      SessionResultType.qualifying => await _qualifyingEntries(year, round),
      _ => const <SessionResultEntry>[],
    };
    return SessionResult(
      season: season,
      round: round,
      raceName: raceRows.single['name'] as String? ?? '',
      type: type,
      entries: entries,
      sourceName: sourceName,
    );
  }

  Future<List<SessionResultEntry>> _raceEntries(int year, int round) async {
    final rows = await _ready.rawQuery(
      '''
      SELECT
        rd.position_number, rd.position_text,
        rd.driver_number, rd.driver_id, rd.constructor_id,
        d.full_name, d.abbreviation,
        c.full_name AS constructor,
        rd.race_laps, rd.race_time, rd.race_time_millis,
        rd.race_gap, rd.race_interval, rd.race_reason_retired,
        rd.race_points, rd.race_grid_position_number,
        fl.fastest_lap_lap, fl.fastest_lap_time
      FROM race_data rd
      JOIN race r ON r.id = rd.race_id
      JOIN driver d ON d.id = rd.driver_id
      JOIN constructor c ON c.id = rd.constructor_id
      LEFT JOIN race_data fl
        ON fl.race_id = r.id
        AND fl.driver_id = rd.driver_id
        AND fl.type = 'FASTEST_LAP'
      WHERE r.year = ? AND r.round = ? AND rd.type = 'RACE_RESULT'
      ORDER BY rd.position_display_order
    ''',
      [year, round],
    );
    return rows.map(F1dbArchiveMapper.raceResult).toList(growable: false);
  }

  Future<List<SessionResultEntry>> _qualifyingEntries(
    int year,
    int round,
  ) async {
    final rows = await _ready.rawQuery(
      '''
      SELECT
        rd.position_number, rd.position_text,
        rd.driver_number, rd.driver_id, rd.constructor_id,
        d.full_name, d.abbreviation,
        c.full_name AS constructor,
        rd.qualifying_laps,
        rd.qualifying_q1, rd.qualifying_q2, rd.qualifying_q3,
        rd.qualifying_gap
      FROM race_data rd
      JOIN race r ON r.id = rd.race_id
      JOIN driver d ON d.id = rd.driver_id
      JOIN constructor c ON c.id = rd.constructor_id
      WHERE r.year = ? AND r.round = ? AND rd.type = 'QUALIFYING_RESULT'
      ORDER BY rd.position_display_order
    ''',
      [year, round],
    );
    return rows.map(F1dbArchiveMapper.qualifyingResult).toList(growable: false);
  }

  Future<void> _closeDatabase() async {
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) await database.close();
  }

  @override
  Future<void> close() async {
    _generation++;
    await _closeDatabase();
  }

  @override
  void dispose() {
    unawaited(close());
  }
}
