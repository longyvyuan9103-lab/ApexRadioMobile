import 'package:sqflite/sqflite.dart';

import 'f1db_asset_installer.dart';

abstract interface class F1dbPocRunner {
  Future<F1dbPocReport> run();

  Future<void> close();
}

class F1dbPocReport {
  const F1dbPocReport({
    required this.installation,
    required this.sqliteVersion,
    required this.integrity,
    required this.integrityMs,
    required this.queryMs,
    required this.checks,
    required this.podium,
    required this.mcLarenDrivers,
    required this.writeRejected,
    required this.databaseUnchanged,
  });

  final F1dbAssetInstallResult installation;
  final String sqliteVersion;
  final String integrity;
  final int integrityMs;
  final int queryMs;
  final Map<String, Object?> checks;
  final List<Map<String, Object?>> podium;
  final List<String> mcLarenDrivers;
  final bool writeRejected;
  final bool databaseUnchanged;

  Map<String, Object?> toJson() => {
    'status': 'ANDROID_SQLITE_POC_PASSED',
    'release': F1dbAssetManifest.pinned.release,
    'installation': installation.toJson(),
    'sqlite_version': sqliteVersion,
    'integrity_check': integrity,
    'integrity_ms': integrityMs,
    'representative_query_ms': queryMs,
    'checks': checks,
    'abu_dhabi_2024_top3': podium,
    'mclaren_2024_formal_drivers': mcLarenDrivers,
    'read_only_write_rejected': writeRejected,
    'database_unchanged_after_queries': databaseUnchanged,
  };
}

class F1dbPocRepository implements F1dbPocRunner {
  F1dbPocRepository({F1dbAssetInstaller? installer})
    : installer = installer ?? F1dbAssetInstaller();

  final F1dbAssetInstaller installer;
  Database? _database;
  Future<Database>? _opening;

  Future<Database> _open(String path) {
    final existing = _database;
    if (existing != null && existing.isOpen) return Future.value(existing);
    return _opening ??= _openOnce(path);
  }

  Future<Database> _openOnce(String path) async {
    try {
      final database = await openDatabase(
        path,
        readOnly: true,
        singleInstance: true,
      );
      _database = database;
      return database;
    } finally {
      _opening = null;
    }
  }

  Map<String, Object?> _single(List<Map<String, Object?>> rows) {
    if (rows.length != 1) {
      throw StateError('POC 查询预期一行，实际 ${rows.length} 行');
    }
    return rows.single;
  }

  void _require(bool condition, String message) {
    if (!condition) throw StateError(message);
  }

  @override
  Future<F1dbPocReport> run() async {
    final installation = await installer.install();
    final database = await _open(installation.path);
    await database.execute('PRAGMA query_only = ON');
    final queryOnly = _single(await database.rawQuery('PRAGMA query_only'));
    _require((queryOnly.values.single as num) == 1, 'query_only 未开启');

    final sqliteVersion =
        _single(
              await database.rawQuery('SELECT sqlite_version() AS version'),
            )['version']
            as String;
    final integrityWatch = Stopwatch()..start();
    final integrity =
        _single(await database.rawQuery('PRAGMA integrity_check')).values.single
            as String;
    integrityWatch.stop();
    _require(integrity == 'ok', 'Android SQLite 完整性失败：$integrity');

    final queryWatch = Stopwatch()..start();
    final seasons = _single(
      await database.rawQuery(
        'SELECT MIN(year) AS first_year, MAX(year) AS last_year, COUNT(*) AS season_count FROM season',
      ),
    );
    final raceCount = _single(
      await database.rawQuery(
        'SELECT COUNT(*) AS races FROM race WHERE year = 2024',
      ),
    );
    final driverChampion = _single(
      await database.rawQuery(
        "SELECT d.full_name, s.points FROM season_driver_standing s JOIN driver d ON d.id = s.driver_id WHERE s.year = 2024 ORDER BY s.position_display_order LIMIT 1",
      ),
    );
    final constructorChampion = _single(
      await database.rawQuery(
        "SELECT c.full_name, s.points FROM season_constructor_standing s JOIN constructor c ON c.id = s.constructor_id WHERE s.year = 2024 ORDER BY s.position_display_order LIMIT 1",
      ),
    );
    final race = _single(
      await database.rawQuery(
        "SELECT gp.full_name AS grand_prix, c.full_name AS circuit, r.course_length, r.laps, r.distance FROM race r JOIN grand_prix gp ON gp.id = r.grand_prix_id JOIN circuit c ON c.id = r.circuit_id WHERE r.year = 2024 AND r.round = 24",
      ),
    );
    final podium = await database.rawQuery(
      "SELECT rd.position_number, d.full_name, c.full_name AS constructor, rd.race_time, rd.race_gap, rd.race_interval FROM race_data rd JOIN race r ON r.id = rd.race_id JOIN driver d ON d.id = rd.driver_id JOIN constructor c ON c.id = rd.constructor_id WHERE r.year = 2024 AND r.round = 24 AND rd.type = 'RACE_RESULT' ORDER BY rd.position_display_order LIMIT 3",
    );
    final rosterRows = await database.rawQuery(
      "SELECT d.full_name FROM season_entrant_driver sed JOIN driver d ON d.id = sed.driver_id WHERE sed.year = 2024 AND sed.constructor_id = 'mclaren' AND sed.test_driver = 0 ORDER BY d.full_name",
    );
    final roster = rosterRows.map((row) => row['full_name'] as String).toList();

    _require(seasons['first_year'] == 1950, '首个赛季不是 1950');
    _require(seasons['last_year'] == 2026, '最后赛季不是 2026');
    _require(seasons['season_count'] == 77, '赛季总数不是 77');
    _require(raceCount['races'] == 24, '2024 比赛数不是 24');
    _require(driverChampion['points'] == 437, '2024 车手冠军积分不符');
    _require(
      driverChampion['full_name'] == 'Max Emilian Verstappen',
      '2024 车手冠军不符',
    );
    _require(constructorChampion['points'] == 666, '2024 车队冠军积分不符');
    _require(
      constructorChampion['full_name'] == 'McLaren Racing',
      '2024 车队冠军不符',
    );
    _require(race['circuit'] == 'Yas Marina Circuit', '2024 第 24 轮赛道不符');
    _require((race['course_length'] as num).toDouble() == 5.281, '赛道长度不符');
    _require(race['laps'] == 58, '比赛圈数不符');
    _require((race['distance'] as num).toDouble() == 306.183, '比赛里程不符');
    _require(podium.length == 3, '正赛前三数量不符');
    _require(podium[0]['full_name'] == 'Lando Norris', '正赛冠军不符');
    _require(podium[0]['race_time'] == '1:26:33.291', '冠军总时间不符');
    _require(podium[1]['race_gap'] == '+5.832', '第二名差距不符');
    _require(podium[2]['race_gap'] == '+31.928', '第三名差距不符');
    _require(
      roster.length == 2 &&
          roster[0] == 'Lando Norris' &&
          roster[1] == 'Oscar Jack Piastri',
      'McLaren 正式车手筛选不符',
    );

    var writeRejected = false;
    try {
      await database.execute(
        'CREATE TABLE apex_radio_poc_forbidden (id INTEGER PRIMARY KEY)',
      );
    } on DatabaseException {
      writeRejected = true;
    }
    _require(writeRejected, '只读连接没有拒绝写入');
    final forbidden = _single(
      await database.rawQuery(
        "SELECT COUNT(*) AS count FROM sqlite_master WHERE type = 'table' AND name = 'apex_radio_poc_forbidden'",
      ),
    );
    _require(forbidden['count'] == 0, '只读验证产生了业务表');
    queryWatch.stop();

    final databaseUnchanged =
        await installer.hashFile(installation.path) ==
        F1dbAssetManifest.pinned.sha256;
    _require(databaseUnchanged, '查询后数据库哈希发生变化');

    return F1dbPocReport(
      installation: installation,
      sqliteVersion: sqliteVersion,
      integrity: integrity,
      integrityMs: integrityWatch.elapsedMilliseconds,
      queryMs: queryWatch.elapsedMilliseconds,
      checks: {
        'query_only': 1,
        'first_year': seasons['first_year'],
        'last_year': seasons['last_year'],
        'season_count': seasons['season_count'],
        'races_2024': raceCount['races'],
        'driver_champion': driverChampion['full_name'],
        'driver_champion_points': driverChampion['points'],
        'constructor_champion': constructorChampion['full_name'],
        'constructor_champion_points': constructorChampion['points'],
        'circuit': race['circuit'],
        'course_length_km': race['course_length'],
        'laps': race['laps'],
        'distance_km': race['distance'],
        'forbidden_table_count': forbidden['count'],
      },
      podium: podium,
      mcLarenDrivers: roster,
      writeRejected: writeRejected,
      databaseUnchanged: databaseUnchanged,
    );
  }

  @override
  Future<void> close() async {
    final opening = _opening;
    if (opening != null) {
      try {
        await opening;
      } catch (_) {
        return;
      }
    }
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) await database.close();
  }
}
