/// Domain models and identifiers for the system-calendar and local-reminder
/// subsystems.
///
/// Two things are deliberately kept apart:
///  * the *calendar* subsystem mirrors events into the Android calendar
///    provider and owns the mapping between internal ids and system event ids;
///  * the *reminder* subsystem owns local alarms and never depends on the
///    calendar being present.
library;

/// Scope of a user subscription.
enum SubscriptionScope { season, race, session }

/// What a user asked to be reminded about.
enum ReminderRule {
  /// Fire exactly when the session starts.
  atStart,

  /// Fire a fixed number of minutes before the session starts.
  leadMinutes;

  String get storageValue => switch (this) {
    ReminderRule.atStart => 'at_start',
    ReminderRule.leadMinutes => 'lead_minutes',
  };

  static ReminderRule fromStorage(String value) =>
      value == 'lead_minutes' ? ReminderRule.leadMinutes : ReminderRule.atStart;
}

/// Status of one calendar event in the Android calendar provider.
enum CalendarSyncStatus {
  synced,
  pending,
  conflict,
  missing,
  failed,

  /// The user edited the event outside the application and chose to keep
  /// that version. The application does not overwrite it on the next
  /// synchronisation.
  edited;

  String get storageValue => name;

  static CalendarSyncStatus fromStorage(String value) =>
      CalendarSyncStatus.values.firstWhere(
        (item) => item.name == value,
        orElse: () => CalendarSyncStatus.pending,
      );
}

/// Lifecycle of one scheduled local reminder.
enum ReminderState {
  scheduled,
  fired,
  cancelled,
  expired,
  failed;

  String get storageValue => name;

  static ReminderState fromStorage(String value) =>
      ReminderState.values.firstWhere(
        (item) => item.name == value,
        orElse: () => ReminderState.scheduled,
      );
}

/// Builds the stable internal identity of a session.
///
/// The display label is never part of the key: renaming a label must not
/// orphan an existing subscription or calendar event.
String internalEventId({
  required String season,
  required int round,
  required String sessionKey,
}) {
  if (season.isEmpty) {
    throw ArgumentError('赛季编号不能为空，赛事阶段标识必须唯一。');
  }
  if (sessionKey.isEmpty) {
    throw ArgumentError('赛事环节标识不能为空，赛事阶段标识必须唯一。');
  }
  return 'apex:$season:$round:$sessionKey';
}

/// Stable content fingerprint of a session snapshot.
///
/// The upstream schedule source publishes no version marker, so changes are
/// detected by comparing this fingerprint. It covers every field that can
/// change the rendered calendar event.
String sessionFingerprint({
  required int? utcStartMillis,
  required bool hasExplicitTime,
  required int? utcEndMillis,
  required bool hasExplicitEnd,
  required String tzName,
  required String dateText,
  required String sessionLabel,
}) {
  final canonical = [
    utcStartMillis?.toString() ?? 'null',
    hasExplicitTime ? '1' : '0',
    utcEndMillis?.toString() ?? 'null',
    hasExplicitEnd ? '1' : '0',
    tzName,
    dateText,
    sessionLabel,
  ].join('|');
  return contentHash(canonical);
}

/// Fingerprint of the data written into a system calendar event.
///
/// Used to detect that the user edited an event outside the app.
String calendarEventFingerprint({
  required String title,
  required int startMillis,
  required int endMillis,
}) {
  final canonical = [
    title,
    startMillis.toString(),
    endMillis.toString(),
  ].join('|');
  return contentHash(canonical);
}

/// Deterministic 64-bit FNV-1a hash rendered as hexadecimal.
///
/// A stable, dependency-free fingerprint is enough here: it is only compared
/// for equality, never used for security.
String contentHash(String value) {
  var hash = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * prime) & 0xFFFFFFFFFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

/// A calendar the user can pick as the write target.
class CalendarTarget {
  const CalendarTarget({
    required this.id,
    required this.displayName,
    required this.accountName,
    required this.accessLevel,
    required this.isPrimary,
    required this.canWrite,
  });

  final int id;
  final String displayName;
  final String accountName;

  /// `CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL`
  final int accessLevel;
  final bool isPrimary;
  final bool canWrite;
}

/// One event that should exist in the Android calendar provider.
class CalendarEventDraft {
  const CalendarEventDraft({
    required this.internalEventId,
    required this.calendarId,
    this.systemEventId,
    this.systemReminderId,
    required this.title,
    required this.description,
    required this.startUtcMillis,
    required this.endUtcMillis,
    required this.reminderMinutes,
    this.hasExplicitEnd = true,
  });

  final String internalEventId;
  final int calendarId;

  /// Existing system event id, set when the draft updates an event.
  final int? systemEventId;

  /// Row id of the alert this application owns inside the calendar
  /// provider. Set when the draft updates an event.
  final int? systemReminderId;
  final String title;
  final String description;

  /// UTC instant of the start, in milliseconds.
  ///
  /// A session without an explicit time is never written, so this value is
  /// always a real instant from the schedule source.
  final int startUtcMillis;

  /// Effective end of the event in UTC milliseconds.
  ///
  /// The Android calendar provider rejects an event without an end, so the
  /// value is always present. When the schedule source publishes no end time
  /// the end equals the start: the event is a point in time, not an invented
  /// duration. [hasExplicitEnd] keeps that difference visible.
  final int endUtcMillis;

  /// Alerts stored in the calendar provider, in minutes before the start.
  ///
  /// The calendar subsystem owns exactly one alert per event. The values
  /// are the same in the create and in the update path, so an updated event
  /// never differs from a created one only in its alert.
  final List<int> reminderMinutes;

  /// False when [endUtcMillis] is a placeholder equal to the start.
  final bool hasExplicitEnd;

}

/// Result of one calendar operation.
class CalendarOperationResult {
  const CalendarOperationResult({
    required this.internalEventId,
    required this.success,
    this.systemEventId,
    this.systemReminderId,
    this.error,
  });

  final String internalEventId;
  final bool success;
  final int? systemEventId;

  /// Row id of the alert the application owns after the operation.
  final int? systemReminderId;
  final String? error;
}

/// An event read back from the Android calendar provider.
class CalendarEventRecord {
  const CalendarEventRecord({
    required this.systemEventId,
    required this.calendarId,
    required this.title,
    required this.startUtcMillis,
    required this.endUtcMillis,
    required this.reminderMinutes,
    required this.customAppPackage,
    required this.customAppUri,
  });

  final int systemEventId;
  final int calendarId;
  final String title;

  /// UTC instants of the event as the calendar provider stores them.
  final int startUtcMillis;
  final int endUtcMillis;

  /// Alerts the provider stores for this event, in minutes before the start.
  final List<int> reminderMinutes;
  final String? customAppPackage;
  final String? customAppUri;
}

/// State of one runtime permission.
enum PermissionState {
  /// The permission was never requested.
  notRequested,

  /// The user granted the permission.
  granted,

  /// The user denied the permission but the system would still show a dialog.
  denied,

  /// The user denied the permission permanently. Only the system settings can
  /// grant it again, so the app must not show another request dialog.
  permanentlyDenied;

  String get label => switch (this) {
    PermissionState.notRequested => '未申请',
    PermissionState.granted => '已授权',
    PermissionState.denied => '已拒绝',
    PermissionState.permanentlyDenied => '已永久拒绝，需在系统设置中开启',
  };

  static PermissionState fromPlatform({
    required bool granted,
    required bool requested,
    required bool canAskAgain,
  }) {
    if (granted) return PermissionState.granted;
    if (!requested) return PermissionState.notRequested;
    return canAskAgain ? PermissionState.denied : PermissionState.permanentlyDenied;
  }
}

/// Status of one permission, including whether the app may ask again.
class PermissionStatus {
  const PermissionStatus({
    required this.state,
    required this.canAskAgain,
  });

  const PermissionStatus.notRequested()
    : state = PermissionState.notRequested,
      canAskAgain = true;

  final PermissionState state;
  final bool canAskAgain;

  bool get granted => state == PermissionState.granted;
  bool get denied => state == PermissionState.denied;
  bool get permanentlyDenied => state == PermissionState.permanentlyDenied;
  bool get needsSystemSettings => permanentlyDenied;
}

/// Permission and capability state reported by the platform.
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.calendarRead,
    required this.calendarWrite,
    required this.notifications,
    required this.canScheduleExactAlarms,
  });

  const PlatformCapabilities.unavailable()
    : calendarRead = const PermissionStatus.notRequested(),
      calendarWrite = const PermissionStatus.notRequested(),
      notifications = const PermissionStatus.notRequested(),
      canScheduleExactAlarms = false;

  final PermissionStatus calendarRead;
  final PermissionStatus calendarWrite;
  final PermissionStatus notifications;

  /// False when Android 12+ exact-alarm access was not granted. Reminders then
  /// fall back to inexact alarms and the UI must say delivery can be late.
  final bool canScheduleExactAlarms;

  bool get canWriteCalendar =>
      calendarRead.granted && calendarWrite.granted;

  bool get notificationsGranted => notifications.granted;

  /// True when at least one permission was denied and can be asked again.
  bool get hasDeniableRequest => calendarRead.denied ||
      calendarWrite.denied ||
      notifications.denied;

  /// True when a permission was permanently denied and only the system
  /// settings can restore it.
  bool get needsSystemSettings => calendarRead.needsSystemSettings ||
      calendarWrite.needsSystemSettings ||
      notifications.needsSystemSettings;
}

/// One scheduled local alarm request.
class ReminderSchedule {
  const ReminderSchedule({
    required this.reminderId,
    required this.triggerUtcMillis,
    required this.title,
    required this.body,
    required this.channelId,
  });

  final String reminderId;
  final int triggerUtcMillis;
  final String title;
  final String body;
  final String channelId;
}

/// Result of a scheduling request.
class ReminderScheduleResult {
  const ReminderScheduleResult({
    required this.reminderId,
    required this.success,
    required this.exact,
    this.scheduleId,
    this.error,
  });

  final String reminderId;
  final bool success;

  /// True when the platform accepted an exact alarm, false when it fell back
  /// to an inexact one.
  final bool exact;
  final String? scheduleId;
  final String? error;
}

/// Outcome of a runtime permission request.
class PermissionRequestResult {
  const PermissionRequestResult({
    required this.granted,
    this.needsSettings = false,
  });

  final bool granted;

  /// True when the permission was permanently denied and the user has to use
  /// the system settings. The app must not show another request dialog.
  final bool needsSettings;
}

/// Review state of a session that is no longer published by the schedule
/// source.
///
/// A missing entry is not proof that a race was cancelled, so such a session is
/// kept until the user decides what to do with it.
enum SessionReviewState {
  /// Published by the source.
  active,

  /// The session disappeared from the source and waits for a user decision.
  pendingReview,

  /// The user decided to keep the existing calendar event.
  kept,

  /// The user confirmed the session is gone; the calendar event was removed.
  cancelled;

  String get storageValue => switch (this) {
    SessionReviewState.active => 'active',
    SessionReviewState.pendingReview => 'pending_review',
    SessionReviewState.kept => 'kept',
    SessionReviewState.cancelled => 'cancelled',
  };

  static SessionReviewState fromStorage(String value) =>
      SessionReviewState.values.firstWhere(
        (item) => item.storageValue == value,
        orElse: () => SessionReviewState.active,
      );
}

/// How a conflict between the official schedule and a user edited calendar
/// event is resolved.
enum ConflictResolution {
  /// Keep the edit the user made in the system calendar.
  keepUserEdit,

  /// Overwrite the user edit with the official schedule.
  overwriteWithOfficial,

  /// Cancel the subscription and remove the event created by this app.
  cancelSubscription;

  String get label => switch (this) {
    ConflictResolution.keepUserEdit => '保留我的修改',
    ConflictResolution.overwriteWithOfficial => '使用官方赛程覆盖',
    ConflictResolution.cancelSubscription => '取消订阅',
  };
}
