import '../domain/calendar.dart';

/// Snapshot of one session as published by the schedule source.
///
/// The snapshot is the baseline used to detect schedule changes: the source
/// publishes no version marker, so [dataVersion] carries a content
/// fingerprint instead.
class SessionSnapshot {
  const SessionSnapshot({
    required this.internalEventId,
    required this.season,
    required this.round,
    required this.sessionKey,
    required this.sessionLabel,
    required this.raceName,
    required this.circuitId,
    required this.utcStartMillis,
    required this.hasExplicitTime,
    required this.utcEndMillis,
    required this.hasExplicitEnd,
    required this.tzName,
    required this.dateText,
    required this.sourceName,
    required this.dataVersion,
    required this.fetchedAtMillis,
    this.reviewState = SessionReviewState.active,
  });

  final String internalEventId;
  final String season;
  final int round;
  final String sessionKey;
  final String sessionLabel;
  final String raceName;
  final String circuitId;
  final int? utcStartMillis;
  final bool hasExplicitTime;
  final int? utcEndMillis;
  final bool hasExplicitEnd;
  final String tzName;
  final String dateText;
  final String sourceName;
  final String dataVersion;
  final int fetchedAtMillis;

  /// Whether the session is still published by the source, or is waiting for a
  /// user decision after it disappeared.
  final SessionReviewState reviewState;
}

/// A user's wish to follow a season, a race or a single session.
class Subscription {
  const Subscription({
    required this.subscriptionId,
    required this.scope,
    required this.internalEventId,
    required this.season,
    required this.round,
    required this.calendarId,
    required this.calendarEnabled,
    required this.reminderEnabled,
    required this.leadMinutes,
    required this.createdAtMillis,
    required this.cancelledAtMillis,
    this.reminderRule = ReminderRule.atStart,
  });

  final String subscriptionId;
  final SubscriptionScope scope;

  /// Empty for season and race scopes.
  final String internalEventId;
  final String season;
  final int? round;

  /// Target calendar in the Android calendar provider. Null means the user
  /// has not chosen one yet.
  final int? calendarId;
  final bool calendarEnabled;
  final bool reminderEnabled;
  final int leadMinutes;
  final int createdAtMillis;
  final int? cancelledAtMillis;

  /// Rule of the local reminder. It is stored so that a later schedule
  /// change can rebuild the alarm with the same offset.
  final ReminderRule reminderRule;

  bool get isActive => cancelledAtMillis == null;

  Subscription copyWith({
    int? calendarId,
    bool? calendarEnabled,
    bool? reminderEnabled,
    int? leadMinutes,
    int? cancelledAtMillis,
    ReminderRule? reminderRule,
  }) => Subscription(
    subscriptionId: subscriptionId,
    scope: scope,
    internalEventId: internalEventId,
    season: season,
    round: round,
    calendarId: calendarId ?? this.calendarId,
    calendarEnabled: calendarEnabled ?? this.calendarEnabled,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    createdAtMillis: createdAtMillis,
    cancelledAtMillis: cancelledAtMillis ?? this.cancelledAtMillis,
    reminderRule: reminderRule ?? this.reminderRule,
  );
}

/// Mapping between an internal event id and an Android calendar event.
class CalendarEventLink {
  const CalendarEventLink({
    required this.internalEventId,
    required this.systemEventId,
    required this.calendarId,
    required this.customAppPackage,
    required this.customAppUri,
    required this.lastSyncedAtMillis,
    required this.syncedFingerprint,
    required this.syncStatus,
    required this.lastError,
    this.alertMinutes = -1,
    this.systemReminderId,
  });

  /// Creates a mapping for an event that was never written successfully.
  ///
  /// The system event id stays null, so the next synchronisation knows that
  /// the event has to be created instead of updated.
  const CalendarEventLink.failed({
    required this.internalEventId,
    required this.calendarId,
    required this.customAppPackage,
    required this.customAppUri,
    required this.lastSyncedAtMillis,
    required this.lastError,
  })  : systemEventId = null,
        syncedFingerprint = '',
        syncStatus = CalendarSyncStatus.failed,
        alertMinutes = -1,
        systemReminderId = null;

  final String internalEventId;

  /// Id of the event in the Android calendar provider.
  ///
  /// Null while the event was never created or the creation failed. A null
  /// id is retried on the next synchronisation; it is never stored as 0,
  /// because 0 is a valid-looking id that would point at nothing.
  final int? systemEventId;
  final int calendarId;

  /// Written into `CalendarContract.Events.CUSTOM_APP_PACKAGE`.
  final String customAppPackage;

  /// Written into `CalendarContract.Events.CUSTOM_APP_URI`.
  final String customAppUri;
  final int lastSyncedAtMillis;

  /// Fingerprint of the event as written, used to detect user edits.
  final String syncedFingerprint;
  final CalendarSyncStatus syncStatus;
  final String? lastError;

  /// Offset of the alert this application wrote into the calendar provider,
  /// in minutes before the start. -1 means the application wrote no alert.
  ///
  /// The alert of the calendar subsystem is owned by this application and is
  /// separate from the local alarm of the reminder subsystem.
  final int alertMinutes;

  /// Row id of the alert inside the calendar provider.
  ///
  /// Only this row belongs to the application. An update adjusts it and
  /// leaves alerts the user added untouched.
  final int? systemReminderId;

  /// Copies the mapping with a new state.
  CalendarEventLink copyWithStatus(
    CalendarSyncStatus status, {
    int? systemEventId,
    int? calendarId,
    String? customAppPackage,
    String? customAppUri,
    int? lastSyncedAtMillis,
    String? syncedFingerprint,
    int? alertMinutes,
    int? systemReminderId,
    String? lastError,
  }) => CalendarEventLink(
    internalEventId: internalEventId,
    systemEventId: systemEventId ?? this.systemEventId,
    calendarId: calendarId ?? this.calendarId,
    customAppPackage: customAppPackage ?? this.customAppPackage,
    customAppUri: customAppUri ?? this.customAppUri,
    lastSyncedAtMillis: lastSyncedAtMillis ?? this.lastSyncedAtMillis,
    syncedFingerprint: syncedFingerprint ?? this.syncedFingerprint,
    syncStatus: status,
    lastError: lastError,
    alertMinutes: alertMinutes ?? this.alertMinutes,
    systemReminderId: systemReminderId ?? this.systemReminderId,
  );
}

/// One scheduled local reminder.
class ReminderRecord {
  const ReminderRecord({
    required this.reminderId,
    required this.internalEventId,
    required this.rule,
    required this.leadMinutes,
    required this.triggerUtcMillis,
    required this.scheduleId,
    required this.state,
    required this.lastResult,
    required this.lastAttemptMillis,
    required this.updatedAtMillis,
  });

  final String reminderId;
  final String internalEventId;
  final ReminderRule rule;
  final int leadMinutes;
  final int triggerUtcMillis;

  /// Platform-side alarm identity.
  final String? scheduleId;
  final ReminderState state;
  final String? lastResult;
  final int? lastAttemptMillis;
  final int updatedAtMillis;

  ReminderRecord copyWith({
    ReminderRule? rule,
    int? leadMinutes,
    int? triggerUtcMillis,
    String? scheduleId,
    ReminderState? state,
    String? lastResult,
    int? lastAttemptMillis,
    int? updatedAtMillis,
  }) => ReminderRecord(
    reminderId: reminderId,
    internalEventId: internalEventId,
    rule: rule ?? this.rule,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    triggerUtcMillis: triggerUtcMillis ?? this.triggerUtcMillis,
    scheduleId: scheduleId ?? this.scheduleId,
    state: state ?? this.state,
    lastResult: lastResult ?? this.lastResult,
    lastAttemptMillis: lastAttemptMillis ?? this.lastAttemptMillis,
    updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
  );
}

/// One recorded synchronisation run.
class SyncRun {
  const SyncRun({
    required this.runId,
    required this.startedAtMillis,
    required this.sourceName,
    required this.changedCount,
    required this.note,
  });

  final int runId;
  final int startedAtMillis;
  final String sourceName;
  final int changedCount;
  final String? note;
}

/// Storage for subscriptions, calendar mappings, reminders and sync history.
///
/// The interface exists so the business rules can be tested without a device,
/// while the production implementation uses sqflite.
abstract interface class AppStore {
  Future<void> open();

  Future<void> close();

  /// Runs [action] atomically. Implementations must roll back on error.
  Future<T> transaction<T>(Future<T> Function() action);

  Future<void> upsertSessionSnapshots(List<SessionSnapshot> snapshots);

  Future<List<SessionSnapshot>> sessionSnapshots({
    String? season,
    SessionReviewState? reviewState,
  });

  /// Marks sessions that disappeared from the source as waiting for review.
  Future<void> markSessionsForReview(List<String> internalEventIds);

  /// Updates the review state of one session.
  Future<void> setSessionReviewState(
    String internalEventId,
    SessionReviewState reviewState,
  );

  Future<SessionSnapshot?> sessionSnapshot(String internalEventId);

  /// Inserts or updates a subscription. Re-subscribing an existing scope
  /// updates the row instead of creating a duplicate.
  Future<Subscription> upsertSubscription(Subscription subscription);

  Future<List<Subscription>> subscriptions({bool includeCancelled = false});

  Future<Subscription?> subscription(String subscriptionId);

  Future<void> cancelSubscription(
    String subscriptionId, {
    required int atMillis,
  });

  Future<void> upsertCalendarEventLink(CalendarEventLink link);

  Future<CalendarEventLink?> calendarEventLink(String internalEventId);

  Future<List<CalendarEventLink>> calendarEventLinks();

  /// Records that a subscription requires a session to exist in the system
  /// calendar.
  ///
  /// The mapping is many to many: a season subscription requires every
  /// session of the season, and a user may also subscribe to a single
  /// session. An event is only removed when no remaining subscription
  /// requires it.
  Future<void> linkSubscriptionEvent(
    String subscriptionId,
    String internalEventId,
  );

  /// Sessions that a subscription requires.
  Future<List<String>> subscriptionEventIds(String subscriptionId);

  /// Subscriptions that still require a session.
  Future<List<String>> subscriptionsRequiring(String internalEventId);

  /// Removes the sessions a subscription no longer requires.
  Future<void> unlinkSubscriptionEvent(
    String subscriptionId,
    List<String> internalEventIds,
  );

  Future<void> deleteCalendarEventLink(String internalEventId);

  Future<void> upsertReminder(ReminderRecord reminder);

  Future<ReminderRecord?> reminder(String reminderId);

  Future<List<ReminderRecord>> reminders({String? state});

  Future<void> deleteReminder(String reminderId);

  Future<int> recordSyncRun({
    required int startedAtMillis,
    required String sourceName,
    required int changedCount,
    String? note,
  });

  Future<List<SyncRun>> syncRuns({int limit = 20});
}
