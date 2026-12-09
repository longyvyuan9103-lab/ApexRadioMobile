/// Schema of the writable application database.
///
/// The statements live outside the store implementation so both the initial
/// creation and every later migration can be reviewed and tested without a
/// device.
abstract final class AppDatabaseSchema {
  /// Current schema version.
  static const int version = 3;

  /// Statements executed on a fresh database.
  static const List<String> createStatements = [
    '''
    CREATE TABLE session_snapshot (
      internal_event_id TEXT PRIMARY KEY,
      season TEXT NOT NULL,
      round INTEGER NOT NULL,
      session_key TEXT NOT NULL,
      session_label TEXT NOT NULL,
      race_name TEXT NOT NULL,
      circuit_id TEXT NOT NULL,
      utc_start_millis INTEGER,
      has_explicit_time INTEGER NOT NULL,
      utc_end_millis INTEGER,
      has_explicit_end INTEGER NOT NULL,
      tz_name TEXT NOT NULL,
      date_text TEXT NOT NULL,
      source_name TEXT NOT NULL,
      data_version TEXT NOT NULL,
      fetched_at_millis INTEGER NOT NULL,
      review_state TEXT NOT NULL DEFAULT 'active'
    )
    ''',
    '''
    CREATE UNIQUE INDEX idx_session_snapshot_identity
      ON session_snapshot(season, round, session_key)
    ''',
    '''
    CREATE TABLE subscription (
      subscription_id TEXT PRIMARY KEY,
      scope TEXT NOT NULL,
      internal_event_id TEXT NOT NULL,
      season TEXT NOT NULL,
      round INTEGER,
      calendar_id INTEGER,
      calendar_enabled INTEGER NOT NULL DEFAULT 0,
      reminder_enabled INTEGER NOT NULL DEFAULT 0,
      lead_minutes INTEGER NOT NULL DEFAULT 10,
      created_at_millis INTEGER NOT NULL,
      cancelled_at_millis INTEGER,
      reminder_rule TEXT NOT NULL DEFAULT 'at_start'
    )
    ''',
    '''
    CREATE UNIQUE INDEX idx_subscription_identity
      ON subscription(scope, season, IFNULL(round, -1), internal_event_id)
    ''',
    '''
    CREATE TABLE subscription_event (
      subscription_id TEXT NOT NULL,
      internal_event_id TEXT NOT NULL,
      PRIMARY KEY (subscription_id, internal_event_id)
    )
    ''',
    '''
    CREATE INDEX idx_subscription_event_event
      ON subscription_event(internal_event_id)
    ''',
    '''
    CREATE TABLE calendar_event_link (
      internal_event_id TEXT PRIMARY KEY,
      system_event_id INTEGER,
      calendar_id INTEGER NOT NULL,
      custom_app_package TEXT NOT NULL,
      custom_app_uri TEXT NOT NULL,
      last_synced_at_millis INTEGER NOT NULL,
      synced_fingerprint TEXT NOT NULL,
      sync_status TEXT NOT NULL,
      last_error TEXT,
      alert_minutes INTEGER NOT NULL DEFAULT -1,
      system_reminder_id INTEGER
    )
    ''',
    '''
    CREATE INDEX idx_calendar_event_link_status
      ON calendar_event_link(sync_status)
    ''',
    '''
    CREATE TABLE reminder (
      reminder_id TEXT PRIMARY KEY,
      internal_event_id TEXT NOT NULL,
      rule TEXT NOT NULL,
      lead_minutes INTEGER NOT NULL,
      trigger_utc_millis INTEGER NOT NULL,
      schedule_id TEXT,
      state TEXT NOT NULL,
      last_result TEXT,
      last_attempt_millis INTEGER,
      updated_at_millis INTEGER NOT NULL
    )
    ''',
    'CREATE INDEX idx_reminder_state ON reminder(state, trigger_utc_millis)',
    '''
    CREATE TABLE sync_run (
      run_id INTEGER PRIMARY KEY AUTOINCREMENT,
      started_at_millis INTEGER NOT NULL,
      source_name TEXT NOT NULL,
      changed_count INTEGER NOT NULL,
      note TEXT
    )
    ''',
  ];

  /// Migration statements keyed by the version that introduced them.
  static const Map<int, List<String>> migrations = {
    2: [
      "ALTER TABLE session_snapshot ADD COLUMN review_state TEXT NOT NULL DEFAULT 'active'",
    ],
    3: [
      // The system event id becomes nullable: a failed creation has no system
      // event yet, and storing 0 would look like a real event id. SQLite
      // cannot relax a NOT NULL constraint in place, so the table is rebuilt
      // with the same rows.
      //
      // The rebuilt table also remembers the alert written into the calendar
      // provider and the row id of that alert, so an update can adjust this
      // application own alert without touching alerts the user added.
      '''
      CREATE TABLE calendar_event_link_v3 (
        internal_event_id TEXT PRIMARY KEY,
        system_event_id INTEGER,
        calendar_id INTEGER NOT NULL,
        custom_app_package TEXT NOT NULL,
        custom_app_uri TEXT NOT NULL,
        last_synced_at_millis INTEGER NOT NULL,
        synced_fingerprint TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        last_error TEXT,
        alert_minutes INTEGER NOT NULL DEFAULT -1,
        system_reminder_id INTEGER
      )
      ''',
      '''
      INSERT INTO calendar_event_link_v3 (
        internal_event_id,
        system_event_id,
        calendar_id,
        custom_app_package,
        custom_app_uri,
        last_synced_at_millis,
        synced_fingerprint,
        sync_status,
        last_error,
        alert_minutes,
        system_reminder_id
      )
      SELECT
        internal_event_id,
        NULLIF(system_event_id, 0),
        calendar_id,
        custom_app_package,
        custom_app_uri,
        last_synced_at_millis,
        synced_fingerprint,
        sync_status,
        last_error,
        -1,
        NULL
      FROM calendar_event_link
      ''',
      'DROP TABLE calendar_event_link',
      'ALTER TABLE calendar_event_link_v3 RENAME TO calendar_event_link',
      '''
      CREATE INDEX idx_calendar_event_link_status
        ON calendar_event_link(sync_status)
      ''',
      "ALTER TABLE subscription ADD COLUMN reminder_rule TEXT NOT NULL DEFAULT 'at_start'",
      '''
      CREATE TABLE subscription_event (
        subscription_id TEXT NOT NULL,
        internal_event_id TEXT NOT NULL,
        PRIMARY KEY (subscription_id, internal_event_id)
      )
      ''',
      '''
      CREATE INDEX idx_subscription_event_event
        ON subscription_event(internal_event_id)
      ''',
    ],
  };

  /// All statements needed to upgrade a database from [oldVersion] to
  /// [newVersion], in order.
  static List<String> statementsForUpgrade(int oldVersion, int newVersion) {
    final statements = <String>[];
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      statements.addAll(migrations[version] ?? const []);
    }
    return statements;
  }
}
