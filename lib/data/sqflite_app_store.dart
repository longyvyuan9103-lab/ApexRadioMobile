import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../domain/calendar.dart';
import 'app_database_schema.dart';
import 'app_store.dart';

/// Writable application database for calendar and reminder state.
///
/// This database is completely separate from the read-only F1DB archive: the
/// archive is an upstream snapshot that must never be modified, while this
/// database holds user-owned state.
class SqfliteAppStore implements AppStore {
  SqfliteAppStore({this.databaseName = defaultDatabaseName, this.databaseFactory});

  /// File name of the application database inside the platform database path.
  static const defaultDatabaseName = 'apex_radio_calendar.db';

  /// Schema version. Bump together with a migration in
  /// [AppDatabaseSchema.migrations].
  static const schemaVersion = AppDatabaseSchema.version;

  final String databaseName;
  final sqflite.DatabaseFactory? databaseFactory;

  sqflite.Database? _database;
  sqflite.DatabaseExecutor? _activeExecutor;

  sqflite.DatabaseExecutor get _exec {
    final active = _activeExecutor;
    if (active != null) return active;
    final database = _database;
    if (database == null) {
      throw StateError('应用数据库尚未打开。');
    }
    return database;
  }

  Future<sqflite.Database> _open() async {
    final existing = _database;
    if (existing != null) return existing;
    final factory = databaseFactory ?? sqflite.databaseFactory;
    final basePath = await factory.getDatabasesPath();
    final path = p.join(basePath, databaseName);
    final database = await factory.openDatabase(
      path,
      options: sqflite.OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _database = database;
    return database;
  }

  @override
  Future<void> open() async {
    await _open();
  }

  @override
  Future<void> close() async {
    final database = _database;
    _database = null;
    if (database != null) await database.close();
  }

  @override
  Future<T> transaction<T>(Future<T> Function() action) async {
    final database = await _open();
    return database.transaction<T>((txn) async {
      final previous = _activeExecutor;
      _activeExecutor = txn;
      try {
        return await action();
      } finally {
        _activeExecutor = previous;
      }
    });
  }

  static Future<void> _onCreate(sqflite.Database database, int version) async {
    final batch = database.batch();
    for (final statement in AppDatabaseSchema.createStatements) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _onUpgrade(
    sqflite.Database database,
    int oldVersion,
    int newVersion,
  ) async {
    final statements = AppDatabaseSchema.statementsForUpgrade(
      oldVersion,
      newVersion,
    );
    if (statements.isEmpty) return;
    final batch = database.batch();
    for (final statement in statements) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> upsertSessionSnapshots(List<SessionSnapshot> snapshots) async {
    if (snapshots.isEmpty) return;
    await _open();
    final batch = _exec.batch();
    for (final snapshot in snapshots) {
      batch.insert(
        'session_snapshot',
        _snapshotValues(snapshot),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<SessionSnapshot>> sessionSnapshots({
    String? season,
    SessionReviewState? reviewState,
  }) async {
    await _open();
    final where = <String>[];
    final args = <Object?>[];
    if (season != null) {
      where.add('season = ?');
      args.add(season);
    }
    if (reviewState != null) {
      where.add('review_state = ?');
      args.add(reviewState.storageValue);
    }
    final rows = await _exec.query(
      'session_snapshot',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: where.isEmpty ? null : args,
      orderBy: 'round ASC, session_key ASC',
    );
    return rows.map(_snapshotFromRow).toList(growable: false);
  }

  @override
  Future<void> markSessionsForReview(List<String> internalEventIds) async {
    if (internalEventIds.isEmpty) return;
    await _open();
    final batch = _exec.batch();
    for (final id in internalEventIds) {
      batch.update(
        'session_snapshot',
        {'review_state': SessionReviewState.pendingReview.storageValue},
        where: 'internal_event_id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> setSessionReviewState(
    String internalEventId,
    SessionReviewState reviewState,
  ) async {
    await _open();
    await _exec.update(
      'session_snapshot',
      {'review_state': reviewState.storageValue},
      where: 'internal_event_id = ?',
      whereArgs: [internalEventId],
    );
  }

  @override
  Future<SessionSnapshot?> sessionSnapshot(String internalEventId) async {
    await _open();
    final rows = await _exec.query(
      'session_snapshot',
      where: 'internal_event_id = ?',
      whereArgs: [internalEventId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _snapshotFromRow(rows.first);
  }

  @override
  Future<Subscription> upsertSubscription(Subscription subscription) async {
    await _open();
    await _exec.insert(
      'subscription',
      _subscriptionValues(subscription),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
    return subscription;
  }

  @override
  Future<List<Subscription>> subscriptions({
    bool includeCancelled = false,
  }) async {
    await _open();
    final rows = await _exec.query(
      'subscription',
      where: includeCancelled ? null : 'cancelled_at_millis IS NULL',
      orderBy: 'season ASC, round ASC, subscription_id ASC',
    );
    return rows.map(_subscriptionFromRow).toList(growable: false);
  }

  @override
  Future<Subscription?> subscription(String subscriptionId) async {
    await _open();
    final rows = await _exec.query(
      'subscription',
      where: 'subscription_id = ?',
      whereArgs: [subscriptionId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _subscriptionFromRow(rows.first);
  }

  @override
  Future<void> cancelSubscription(
    String subscriptionId, {
    required int atMillis,
  }) async {
    await _open();
    await _exec.update(
      'subscription',
      {'cancelled_at_millis': atMillis},
      where: 'subscription_id = ?',
      whereArgs: [subscriptionId],
    );
  }

  @override
  Future<void> upsertCalendarEventLink(CalendarEventLink link) async {
    await _open();
    await _exec.insert(
      'calendar_event_link',
      _linkValues(link),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<CalendarEventLink?> calendarEventLink(String internalEventId) async {
    await _open();
    final rows = await _exec.query(
      'calendar_event_link',
      where: 'internal_event_id = ?',
      whereArgs: [internalEventId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _linkFromRow(rows.first);
  }

  @override
  Future<List<CalendarEventLink>> calendarEventLinks() async {
    await _open();
    final rows = await _exec.query(
      'calendar_event_link',
      orderBy: 'internal_event_id ASC',
    );
    return rows.map(_linkFromRow).toList(growable: false);
  }

  @override
  Future<void> linkSubscriptionEvent(
    String subscriptionId,
    String internalEventId,
  ) async {
    await _open();
    await _exec.insert(
      'subscription_event',
      {
        'subscription_id': subscriptionId,
        'internal_event_id': internalEventId,
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<String>> subscriptionEventIds(String subscriptionId) async {
    await _open();
    final rows = await _exec.query(
      'subscription_event',
      columns: ['internal_event_id'],
      where: 'subscription_id = ?',
      whereArgs: [subscriptionId],
      orderBy: 'internal_event_id ASC',
    );
    return rows
        .map((row) => row['internal_event_id'] as String? ?? '')
        .toList(growable: false);
  }

  @override
  Future<List<String>> subscriptionsRequiring(String internalEventId) async {
    await _open();
    final rows = await _exec.rawQuery(
      '''
      SELECT se.subscription_id
      FROM subscription_event se
      JOIN subscription s ON s.subscription_id = se.subscription_id
      WHERE se.internal_event_id = ? AND s.cancelled_at_millis IS NULL
      ''',
      [internalEventId],
    );
    return rows
        .map((row) => row['subscription_id'] as String? ?? '')
        .toList(growable: false);
  }

  @override
  Future<void> unlinkSubscriptionEvent(
    String subscriptionId,
    List<String> internalEventIds,
  ) async {
    if (internalEventIds.isEmpty) return;
    await _open();
    final batch = _exec.batch();
    for (final id in internalEventIds) {
      batch.delete(
        'subscription_event',
        where: 'subscription_id = ? AND internal_event_id = ?',
        whereArgs: [subscriptionId, id],
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> deleteCalendarEventLink(String internalEventId) async {
    await _open();
    await _exec.delete(
      'calendar_event_link',
      where: 'internal_event_id = ?',
      whereArgs: [internalEventId],
    );
  }

  @override
  Future<void> upsertReminder(ReminderRecord reminder) async {
    await _open();
    await _exec.insert(
      'reminder',
      _reminderValues(reminder),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<ReminderRecord?> reminder(String reminderId) async {
    await _open();
    final rows = await _exec.query(
      'reminder',
      where: 'reminder_id = ?',
      whereArgs: [reminderId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _reminderFromRow(rows.first);
  }

  @override
  Future<List<ReminderRecord>> reminders({String? state}) async {
    await _open();
    final rows = await _exec.query(
      'reminder',
      where: state == null ? null : 'state = ?',
      whereArgs: state == null ? null : [state],
      orderBy: 'trigger_utc_millis ASC',
    );
    return rows.map(_reminderFromRow).toList(growable: false);
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    await _open();
    await _exec.delete(
      'reminder',
      where: 'reminder_id = ?',
      whereArgs: [reminderId],
    );
  }

  @override
  Future<int> recordSyncRun({
    required int startedAtMillis,
    required String sourceName,
    required int changedCount,
    String? note,
  }) async {
    await _open();
    return _exec.insert('sync_run', {
      'started_at_millis': startedAtMillis,
      'source_name': sourceName,
      'changed_count': changedCount,
      'note': note,
    });
  }

  @override
  Future<List<SyncRun>> syncRuns({int limit = 20}) async {
    await _open();
    final rows = await _exec.query(
      'sync_run',
      orderBy: 'run_id DESC',
      limit: limit,
    );
    return rows
        .map(
          (row) => SyncRun(
            runId: (row['run_id'] as num).toInt(),
            startedAtMillis: (row['started_at_millis'] as num).toInt(),
            sourceName: row['source_name'] as String? ?? '',
            changedCount: (row['changed_count'] as num).toInt(),
            note: row['note'] as String?,
          ),
        )
        .toList(growable: false);
  }

  static Map<String, Object?> _snapshotValues(SessionSnapshot snapshot) => {
    'internal_event_id': snapshot.internalEventId,
    'season': snapshot.season,
    'round': snapshot.round,
    'session_key': snapshot.sessionKey,
    'session_label': snapshot.sessionLabel,
    'race_name': snapshot.raceName,
    'circuit_id': snapshot.circuitId,
    'utc_start_millis': snapshot.utcStartMillis,
    'has_explicit_time': snapshot.hasExplicitTime ? 1 : 0,
    'utc_end_millis': snapshot.utcEndMillis,
    'has_explicit_end': snapshot.hasExplicitEnd ? 1 : 0,
    'tz_name': snapshot.tzName,
    'date_text': snapshot.dateText,
    'source_name': snapshot.sourceName,
    'data_version': snapshot.dataVersion,
    'fetched_at_millis': snapshot.fetchedAtMillis,
    'review_state': snapshot.reviewState.storageValue,
  };

  static SessionSnapshot _snapshotFromRow(Map<String, Object?> row) =>
      SessionSnapshot(
        internalEventId: row['internal_event_id'] as String? ?? '',
        season: row['season'] as String? ?? '',
        round: (row['round'] as num?)?.toInt() ?? 0,
        sessionKey: row['session_key'] as String? ?? '',
        sessionLabel: row['session_label'] as String? ?? '',
        raceName: row['race_name'] as String? ?? '',
        circuitId: row['circuit_id'] as String? ?? '',
        utcStartMillis: (row['utc_start_millis'] as num?)?.toInt(),
        hasExplicitTime: ((row['has_explicit_time'] as num?)?.toInt() ?? 0) != 0,
        utcEndMillis: (row['utc_end_millis'] as num?)?.toInt(),
        hasExplicitEnd: ((row['has_explicit_end'] as num?)?.toInt() ?? 0) != 0,
        tzName: row['tz_name'] as String? ?? '',
        dateText: row['date_text'] as String? ?? '',
        sourceName: row['source_name'] as String? ?? '',
        dataVersion: row['data_version'] as String? ?? '',
        fetchedAtMillis: (row['fetched_at_millis'] as num?)?.toInt() ?? 0,
        reviewState: SessionReviewState.fromStorage(
          row['review_state'] as String? ?? 'active',
        ),
      );

  static Map<String, Object?> _subscriptionValues(Subscription value) => {
    'subscription_id': value.subscriptionId,
    'scope': value.scope.name,
    'internal_event_id': value.internalEventId,
    'season': value.season,
    'round': value.round,
    'calendar_id': value.calendarId,
    'calendar_enabled': value.calendarEnabled ? 1 : 0,
    'reminder_enabled': value.reminderEnabled ? 1 : 0,
    'lead_minutes': value.leadMinutes,
    'created_at_millis': value.createdAtMillis,
    'cancelled_at_millis': value.cancelledAtMillis,
    'reminder_rule': value.reminderRule.storageValue,
  };

  static Subscription _subscriptionFromRow(Map<String, Object?> row) =>
      Subscription(
        subscriptionId: row['subscription_id'] as String? ?? '',
        scope: SubscriptionScope.values.firstWhere(
          (item) => item.name == row['scope'],
          orElse: () => SubscriptionScope.session,
        ),
        internalEventId: row['internal_event_id'] as String? ?? '',
        season: row['season'] as String? ?? '',
        round: (row['round'] as num?)?.toInt(),
        calendarId: (row['calendar_id'] as num?)?.toInt(),
        calendarEnabled: ((row['calendar_enabled'] as num?)?.toInt() ?? 0) != 0,
        reminderEnabled: ((row['reminder_enabled'] as num?)?.toInt() ?? 0) != 0,
        leadMinutes: (row['lead_minutes'] as num?)?.toInt() ?? 10,
        createdAtMillis: (row['created_at_millis'] as num?)?.toInt() ?? 0,
        cancelledAtMillis: (row['cancelled_at_millis'] as num?)?.toInt(),
        reminderRule: ReminderRule.fromStorage(
          row['reminder_rule'] as String? ?? 'at_start',
        ),
      );

  static Map<String, Object?> _linkValues(CalendarEventLink link) => {
    'internal_event_id': link.internalEventId,
    'system_event_id': link.systemEventId,
    'calendar_id': link.calendarId,
    'custom_app_package': link.customAppPackage,
    'custom_app_uri': link.customAppUri,
    'last_synced_at_millis': link.lastSyncedAtMillis,
    'synced_fingerprint': link.syncedFingerprint,
    'sync_status': link.syncStatus.storageValue,
    'last_error': link.lastError,
    'alert_minutes': link.alertMinutes,
    'system_reminder_id': link.systemReminderId,
  };

  static CalendarEventLink _linkFromRow(Map<String, Object?> row) =>
      CalendarEventLink(
        internalEventId: row['internal_event_id'] as String? ?? '',
        systemEventId: (row['system_event_id'] as num?)?.toInt(),
        calendarId: (row['calendar_id'] as num?)?.toInt() ?? 0,
        customAppPackage: row['custom_app_package'] as String? ?? '',
        customAppUri: row['custom_app_uri'] as String? ?? '',
        lastSyncedAtMillis: (row['last_synced_at_millis'] as num?)?.toInt() ?? 0,
        syncedFingerprint: row['synced_fingerprint'] as String? ?? '',
        syncStatus: CalendarSyncStatus.fromStorage(
          row['sync_status'] as String? ?? '',
        ),
        lastError: row['last_error'] as String?,
        alertMinutes: (row['alert_minutes'] as num?)?.toInt() ?? -1,
        systemReminderId: (row['system_reminder_id'] as num?)?.toInt(),
      );

  static Map<String, Object?> _reminderValues(ReminderRecord reminder) => {
    'reminder_id': reminder.reminderId,
    'internal_event_id': reminder.internalEventId,
    'rule': reminder.rule.storageValue,
    'lead_minutes': reminder.leadMinutes,
    'trigger_utc_millis': reminder.triggerUtcMillis,
    'schedule_id': reminder.scheduleId,
    'state': reminder.state.storageValue,
    'last_result': reminder.lastResult,
    'last_attempt_millis': reminder.lastAttemptMillis,
    'updated_at_millis': reminder.updatedAtMillis,
  };

  static ReminderRecord _reminderFromRow(Map<String, Object?> row) =>
      ReminderRecord(
        reminderId: row['reminder_id'] as String? ?? '',
        internalEventId: row['internal_event_id'] as String? ?? '',
        rule: ReminderRule.fromStorage(row['rule'] as String? ?? ''),
        leadMinutes: (row['lead_minutes'] as num?)?.toInt() ?? 0,
        triggerUtcMillis: (row['trigger_utc_millis'] as num?)?.toInt() ?? 0,
        scheduleId: row['schedule_id'] as String?,
        state: ReminderState.fromStorage(row['state'] as String? ?? ''),
        lastResult: row['last_result'] as String?,
        lastAttemptMillis: (row['last_attempt_millis'] as num?)?.toInt(),
        updatedAtMillis: (row['updated_at_millis'] as num?)?.toInt() ?? 0,
      );
}
