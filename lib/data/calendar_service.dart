import '../domain/calendar.dart';
import '../domain/race.dart';
import 'app_store.dart';
import 'calendar_gateway.dart';

/// Outcome of one schedule synchronisation.
class ScheduleSyncReport {
  const ScheduleSyncReport({
    required this.added,
    required this.changed,
    required this.unchanged,
    required this.disappeared,
    required this.updatedEvents,
    required this.conflicts,
    required this.missing,
    required this.retried,
    this.rescheduledReminders = const [],
    this.expiredReminders = const [],
    this.failedReminders = const [],
  });

  final List<String> added;
  final List<String> changed;
  final List<String> unchanged;

  /// Sessions that disappeared from the source. They are only marked for
  /// review: a missing entry is not proof that the race was cancelled.
  final List<String> disappeared;
  final List<String> updatedEvents;

  /// Sessions whose system event was edited by the user.
  final List<String> conflicts;

  /// Sessions whose system event was deleted by the user.
  final List<String> missing;

  /// Sessions whose calendar write failed and is retried on the next run.
  final List<String> retried;

  /// Sessions whose local reminder was moved to the new schedule time.
  final List<String> rescheduledReminders;

  /// Sessions whose local reminder lost its trigger time, because the new
  /// start of the session is already in the past.
  final List<String> expiredReminders;

  /// Sessions whose local reminder could not be moved.
  final List<String> failedReminders;

  int get total => added.length + changed.length + unchanged.length;
}

/// Result of writing session snapshots into the system calendar.
class CalendarWriteOutcome {
  const CalendarWriteOutcome({
    required this.created,
    required this.updated,
    required this.skipped,
    required this.conflicts,
    required this.missing,
    required this.failed,
  });

  final List<String> created;
  final List<String> updated;

  /// Sessions without an explicit start time; they are never written with a
  /// fabricated instant.
  final List<String> skipped;
  final List<String> conflicts;
  final List<String> missing;
  final List<String> failed;

  int get affected =>
      created.length +
      updated.length +
      skipped.length +
      conflicts.length +
      missing.length +
      failed.length;
}

/// Result of scheduling local reminders.
class ReminderScheduleOutcome {
  const ReminderScheduleOutcome({
    required this.scheduled,
    required this.skipped,
    required this.expired,
    required this.failed,
    required this.inexact,
  });

  final List<String> scheduled;

  /// Sessions without an explicit start time.
  final List<String> skipped;

  /// Sessions whose trigger time is already in the past.
  final List<String> expired;
  final List<String> failed;

  /// Reminders that fell back to an inexact alarm and can be delivered late.
  final List<String> inexact;
}

/// Result of subscribing to a scope.
class SubscriptionOutcome {
  const SubscriptionOutcome({
    required this.subscription,
    required this.calendar,
    required this.reminders,
    required this.message,
    this.wasExisting = false,
    this.skippedPastTitles = const <String>[],
    this.failedCalendarTitles = const <String>[],
    this.failedReminderTitles = const <String>[],
  });

  final Subscription subscription;
  final CalendarWriteOutcome? calendar;
  final ReminderScheduleOutcome? reminders;
  final String message;

  /// True when the subscription already existed and was updated.
  ///
  /// A scope keeps its identity, so a second subscription of the same scope
  /// updates the existing one. The result says so instead of pretending a
  /// new subscription was created.
  final bool wasExisting;

  /// The sessions that were left out because they already started.
  final List<String> skippedPastTitles;

  /// The sessions whose system calendar event could not be written.
  final List<String> failedCalendarTitles;

  /// The sessions whose local reminder could not be scheduled.
  final List<String> failedReminderTitles;
}

/// Thrown when a scope has no session left that can be subscribed.
///
/// A session that already started cannot be reminded any more, and its
/// event would be a past entry in the system calendar. The subscription
/// flow refuses such a scope instead of storing an empty subscription whose
/// effect the user can never see.
class SubscriptionScopeFinishedException implements Exception {
  const SubscriptionScopeFinishedException(this.scopeLabel, this.skippedTitles);

  /// The scope the user picked, in display form.
  final String scopeLabel;

  /// The sessions that were left out because they already started.
  final List<String> skippedTitles;

  @override
  String toString() => '所选范围的赛事环节都已开始或已结束，无需订阅。';
}

/// Business rules for calendar mirroring and local reminders.
///
/// The two subsystems are independent: calendar mirroring can be switched off
/// while reminders keep working, and reminders can be switched off while the
/// calendar stays in sync.
class CalendarService {
  CalendarService({
    required this.store,
    required this.gateway,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    // The native layer reports fired reminders on the reminder channel.
    gateway.onReminderFired = (reminderId) => markReminderFired(reminderId);
  }

  /// Package name written into `CUSTOM_APP_PACKAGE`.
  static const appPackage = 'dev.apexradio.apex_radio';

  /// Notification channel used for race reminders.
  static const reminderChannelId = 'race_reminders';

  /// Alert the calendar subsystem writes into the system calendar, in
  /// minutes before the start.
  ///
  /// The value follows the rule the user picked for the reminders, so the
  /// entry in the calendar and the local alarm fire at the same moment. The
  /// two subsystems still stay independent: the calendar alert belongs to
  /// the calendar, the alarm to the reminder.
  static int calendarAlertMinutesFor(ReminderRule rule, int leadMinutes) =>
      rule == ReminderRule.leadMinutes ? leadMinutes : 0;

  /// Local store used for subscriptions, calendar mappings and reminders.
  final AppStore store;

  /// Platform bridge for the Android calendar and alarm services.
  final CalendarGateway gateway;

  final DateTime Function() _now;

  /// Builds the snapshots of every session of a season.
  ///
  /// Sessions without an explicit time keep a null start so the calendar layer
  /// can skip them instead of inventing an instant.
  List<SessionSnapshot> buildSnapshots(SeasonData data) {
    final snapshots = <SessionSnapshot>[];
    final fetchedAt = _now().toUtc().millisecondsSinceEpoch;
    for (final race in data.races) {
      for (final session in race.sessions) {
        snapshots.add(
          _snapshotOf(data.season, race, session, data.sourceName, fetchedAt),
        );
      }
    }
    return snapshots;
  }

  SessionSnapshot _snapshotOf(
    String season,
    Race race,
    RaceSession session,
    String sourceName,
    int fetchedAtMillis,
  ) {
    final eventId = internalEventId(
      season: season,
      round: race.round,
      sessionKey: session.sessionKey,
    );
    return SessionSnapshot(
      internalEventId: eventId,
      season: season,
      round: race.round,
      sessionKey: session.sessionKey,
      sessionLabel: session.name,
      raceName: race.name,
      circuitId: race.circuitId,
      utcStartMillis: session.utcStartMillis,
      hasExplicitTime: session.hasExplicitTime,
      utcEndMillis: session.utcEndMillis,
      hasExplicitEnd: session.hasExplicitEnd,
      tzName: session.tzName ?? race.tzName ?? '',
      dateText: session.dateText,
      sourceName: sourceName,
      dataVersion: sessionFingerprint(
        utcStartMillis: session.utcStartMillis,
        hasExplicitTime: session.hasExplicitTime,
        utcEndMillis: session.utcEndMillis,
        hasExplicitEnd: session.hasExplicitEnd,
        tzName: session.tzName ?? race.tzName ?? '',
        dateText: session.dateText,
        sessionLabel: session.name,
      ),
      fetchedAtMillis: fetchedAtMillis,
    );
  }

  /// Stores a fresh schedule and reports what changed.
  ///
  /// The schedule snapshot and the system calendar are two separate stores,
  /// so a failed calendar write must not be lost. Every session that has a
  /// calendar link is reconciled with the current schedule, no matter whether
  /// the schedule itself changed: a link that is still `pending` or `failed`
  /// is written again, and a link that is `synced` is only written when its
  /// content differs from the current schedule.
  Future<ScheduleSyncReport> syncSchedule(SeasonData data) async {
    final incoming = buildSnapshots(data);
    final previous = await store.sessionSnapshots(season: data.season);
    final previousById = {for (final item in previous) item.internalEventId: item};

    final added = <String>[];
    final changed = <String>[];
    final unchanged = <String>[];
    final disappeared = <String>[];

    for (final snapshot in incoming) {
      final before = previousById.remove(snapshot.internalEventId);
      if (before == null) {
        added.add(snapshot.internalEventId);
      } else if (before.dataVersion != snapshot.dataVersion) {
        changed.add(snapshot.internalEventId);
      } else {
        unchanged.add(snapshot.internalEventId);
      }
    }
    // Sessions that vanished from the source are only flagged for review. A
    // missing entry is not proof that the race was cancelled, so nothing is
    // deleted and the user decides what to do.
    for (final snapshot in previousById.values) {
      if (snapshot.reviewState == SessionReviewState.active) {
        disappeared.add(snapshot.internalEventId);
      }
    }
    await store.markSessionsForReview(disappeared);

    await store.upsertSessionSnapshots(incoming);

    final updatedEvents = <String>[];
    final conflicts = <String>[];
    final missing = <String>[];
    final retried = <String>[];
    for (final snapshot in incoming) {
      // The subscription decides which sessions belong in the calendar. The
      // mapping can be missing, for example when the process stopped after
      // the provider accepted the event but before the database was written.
      final owners = await store.subscriptionsRequiring(
        snapshot.internalEventId,
      );
      if (owners.isEmpty) continue;
      // Only a subscription that mirrors the schedule into the system
      // calendar owns a system event. A subscription that keeps the local
      // reminder alone must never write a calendar event, otherwise a
      // synchronisation would add events the user never asked for.
      final calendarOwners = <String>[];
      for (final owner in owners) {
        final subscription = await store.subscription(owner);
        if (subscription == null || !subscription.isActive) continue;
        if (!subscription.calendarEnabled) continue;
        calendarOwners.add(owner);
      }
      if (calendarOwners.isEmpty) continue;
      var link = await store.calendarEventLink(snapshot.internalEventId);
      if (link == null) {
        link = CalendarEventLink.failed(
          internalEventId: snapshot.internalEventId,
          calendarId: await _calendarIdOf(calendarOwners),
          customAppPackage: appPackage,
          customAppUri: snapshot.internalEventId,
          lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
          lastError: '映射缺失，等待重新同步',
        );
        await store.upsertCalendarEventLink(link);
      }
      final needsWrite = changed.contains(snapshot.internalEventId) ||
          link.syncStatus == CalendarSyncStatus.pending ||
          link.syncStatus == CalendarSyncStatus.failed ||
          link.syncStatus == CalendarSyncStatus.missing;
      // A link the user decided to keep in their own version is never
      // overwritten, not even when the schedule changes afterwards.
      if (link.syncStatus == CalendarSyncStatus.edited) continue;
      // Even when the schedule did not change, the system event is read
      // again: the user may have edited or deleted it in the calendar
      // application. A verification never writes.
      _EventSyncStatus status;
      try {
        status = await _writeCalendarEvent(
          snapshot,
          link,
          forceWrite: needsWrite,
        );
      } on CalendarPlatformException catch (error) {
        // The platform refused the operation, for example because the
        // calendar permission was withdrawn. The failure belongs to this
        // session only: the rest of the schedule is still reconciled and the
        // next synchronisation retries this one.
        status = _EventSyncStatus.failed;
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.failed,
            lastError: error.message,
          ),
        );
      }
      if (status == _EventSyncStatus.conflict) {
        conflicts.add(snapshot.internalEventId);
      } else if (status == _EventSyncStatus.missing) {
        missing.add(snapshot.internalEventId);
      } else if (status == _EventSyncStatus.updated) {
        updatedEvents.add(snapshot.internalEventId);
      } else if (status == _EventSyncStatus.created) {
        updatedEvents.add(snapshot.internalEventId);
      } else if (status == _EventSyncStatus.failed) {
        retried.add(snapshot.internalEventId);
      }
    }

    // The calendar event of a session and its local alarm are two
    // independent mirrors of the same schedule. The alarm is reconciled
    // after the events, so a moved session also moves the moment the
    // reminder fires.
    final reminders = await _reconcileReminders(incoming);

    await store.recordSyncRun(
      startedAtMillis: _now().toUtc().millisecondsSinceEpoch,
      sourceName: data.sourceName,
      changedCount: added.length + changed.length + disappeared.length,
      note: '新增 ${added.length}，变更 ${changed.length}，待核实 ${disappeared.length}，提醒重排 ${reminders.rescheduled.length}',
    );

    return ScheduleSyncReport(
      added: added,
      changed: changed,
      unchanged: unchanged,
      disappeared: disappeared,
      updatedEvents: updatedEvents,
      conflicts: conflicts,
      missing: missing,
      retried: retried,
      rescheduledReminders: reminders.rescheduled,
      expiredReminders: reminders.expired,
      failedReminders: reminders.failed,
    );
  }

  /// Subscribes to a season, a race or a single session.
  Future<SubscriptionOutcome> subscribe({
    required SubscriptionScope scope,
    required SeasonData data,
    required Race race,
    RaceSession? session,
    int? calendarId,
    bool calendarEnabled = false,
    bool reminderEnabled = false,
    ReminderRule rule = ReminderRule.atStart,
    int leadMinutes = 10,
  }) async {
    final subscriptionId = _subscriptionId(scope, data.season, race, session);
    final now = _now().toUtc().millisecondsSinceEpoch;
    final existing = await store.subscription(subscriptionId);
    final calendarAlertMinutes = calendarAlertMinutesFor(rule, leadMinutes);

    // A session that already started is left out of the subscription: its
    // reminder cannot be scheduled any more and its event would be a past
    // entry in the system calendar. When nothing is left the scope is
    // refused, so an empty subscription is never stored.
    final scoped = await _scopeSnapshots(scope, data, race, session);
    final snapshots = scoped.kept;
    final skippedPast = scoped.skipped;
    if (snapshots.isEmpty) {
      throw SubscriptionScopeFinishedException(
        _scopeLabel(scope, race, session),
        skippedPast.map((item) => item.sessionLabel).toList(growable: false),
      );
    }

    final subscription = Subscription(
      subscriptionId: subscriptionId,
      scope: scope,
      internalEventId: session == null
          ? ''
          : internalEventId(
              // The season of the loaded schedule is the single source of
              // truth for the identity of a session. The race carries its
              // own copy, which can be empty, so it is never used here.
              season: data.season,
              round: race.round,
              sessionKey: session.sessionKey,
            ),
      season: data.season,
      round: scope == SubscriptionScope.season ? null : race.round,
      calendarId: calendarId ?? existing?.calendarId,
      calendarEnabled: calendarEnabled,
      reminderEnabled: reminderEnabled,
      leadMinutes: leadMinutes,
      createdAtMillis: existing?.createdAtMillis ?? now,
      cancelledAtMillis: null,
      reminderRule: rule,
    );
    await store.upsertSubscription(subscription);

    // The subscription remembers which sessions it requires. A session can
    // belong to more than one subscription, so an event is only removed
    // when no remaining subscription requires it.
    for (final snapshot in snapshots) {
      await store.linkSubscriptionEvent(
        subscriptionId,
        snapshot.internalEventId,
      );
    }

    CalendarWriteOutcome? calendarOutcome;
    if (subscription.calendarEnabled && subscription.calendarId != null) {
      calendarOutcome = await writeCalendarEvents(
        snapshots,
        calendarId: subscription.calendarId!,
        alertMinutes: calendarAlertMinutes,
      );
    }

    ReminderScheduleOutcome? reminderOutcome;
    if (subscription.reminderEnabled) {
      reminderOutcome = await scheduleReminders(
        snapshots,
        rule: rule,
        leadMinutes: leadMinutes,
      );
    }

    // The user needs the names of the sessions that did not make it, not
    // only a count, so the result can name them.
    String labelOf(SessionSnapshot snapshot) {
      if (scope == SubscriptionScope.season) {
        return '${snapshot.raceName} · ${snapshot.sessionLabel}';
      }
      return snapshot.sessionLabel;
    }

    String titleOf(String internalEventId) {
      for (final snapshot in snapshots) {
        if (snapshot.internalEventId == internalEventId) {
          return labelOf(snapshot);
        }
      }
      return internalEventId;
    }

    // A cancelled subscription is not an active one: the scope is free
    // again after a cancellation, so it is not reported as an update.
    final wasExisting = existing != null && existing.cancelledAtMillis == null;
    final skippedPastTitles = skippedPast
        .map(labelOf)
        .toList(growable: false);
    final failedCalendarTitles = (calendarOutcome?.failed ?? const <String>[])
        .map(titleOf)
        .toList(growable: false);
    final failedReminderTitles = (reminderOutcome?.failed ?? const <String>[])
        .map(titleOf)
        .toList(growable: false);

    return SubscriptionOutcome(
      subscription: subscription,
      calendar: calendarOutcome,
      reminders: reminderOutcome,
      message: _outcomeMessage(
        subscription,
        calendarOutcome,
        reminderOutcome,
        skippedPastTitles: skippedPastTitles,
        failedCalendarTitles: failedCalendarTitles,
        failedReminderTitles: failedReminderTitles,
        wasExisting: wasExisting,
      ),
      wasExisting: wasExisting,
      skippedPastTitles: skippedPastTitles,
      failedCalendarTitles: failedCalendarTitles,
      failedReminderTitles: failedReminderTitles,
    );
  }

  /// Removes a subscription and the calendar events this application created.
  ///
  /// Only events that are mapped in the local table and carry this
  /// application's `CUSTOM_APP_PACKAGE` are removed. Nothing is matched by
  /// title or by time. An event that another subscription still requires is
  /// kept, so cancelling one subscription never breaks another one.
  Future<void> cancelSubscription(String subscriptionId) async {
    final subscription = await store.subscription(subscriptionId);
    if (subscription == null) return;
    final snapshots = await _scopeSnapshotsOfSubscription(subscription);
    final required = await store.subscriptionEventIds(subscriptionId);
    final links = await store.calendarEventLinks();
    final byId = {for (final link in links) link.internalEventId: link};

    final eventIds = <int>[];
    final obsolete = <String>[];
    for (final snapshot in snapshots) {
      final link = byId[snapshot.internalEventId];
      if (link == null) continue;
      if (link.customAppPackage != appPackage) continue;
      final systemEventId = link.systemEventId;
      if (systemEventId == null) continue;
      final others = await store.subscriptionsRequiring(snapshot.internalEventId);
      final stillRequired = others.any((id) => id != subscriptionId);
      if (stillRequired) continue;
      eventIds.add(systemEventId);
      obsolete.add(snapshot.internalEventId);
    }
    if (eventIds.isNotEmpty) {
      await gateway.deleteEvents(eventIds);
    }
    for (final eventId in obsolete) {
      await store.deleteCalendarEventLink(eventId);
    }
    await store.unlinkSubscriptionEvent(subscriptionId, required);

    final reminders = await store.reminders();
    final owned = <ReminderRecord>[];
    for (final reminder in reminders) {
      if (!required.contains(reminder.internalEventId)) continue;
      // The alarm of a session stays alive only while another subscription
      // that keeps the local reminder still requires it. A subscription
      // that only mirrors the schedule into the system calendar owns no
      // alarm and must not keep one alive.
      final stillRequired = await _anotherSubscriptionKeepsReminder(
        reminder.internalEventId,
        subscriptionId,
      );
      if (stillRequired) continue;
      owned.add(reminder);
    }
    if (owned.isNotEmpty) {
      await gateway.cancelReminders(
        owned.map((item) => item.reminderId).toList(growable: false),
      );
      for (final reminder in owned) {
        await store.deleteReminder(reminder.reminderId);
      }
    }

    await store.cancelSubscription(
      subscriptionId,
      atMillis: _now().toUtc().millisecondsSinceEpoch,
    );
  }

  /// Calendar event links that belong to one subscription.
  Future<List<CalendarEventLink>> linksForSubscription(
    String subscriptionId,
  ) async {
    final subscription = await store.subscription(subscriptionId);
    if (subscription == null) return const [];
    final snapshots = await _scopeSnapshotsOfSubscription(subscription);
    final ids = snapshots.map((item) => item.internalEventId).toSet();
    final links = await store.calendarEventLinks();
    return links
        .where((link) => ids.contains(link.internalEventId))
        .toList(growable: false);
  }

  /// Turns the system calendar mirroring of a subscription on or off.
  ///
  /// The two subsystems stay independent: switching the calendar off never
  /// touches the local alarms, and switching it on writes the events of the
  /// scope again.
  Future<Subscription> setCalendarEnabled(
    String subscriptionId, {
    required bool enabled,
  }) async {
    final subscription = await store.subscription(subscriptionId);
    if (subscription == null) {
      throw StateError('订阅不存在：$subscriptionId');
    }
    final updated = subscription.copyWith(
      calendarEnabled: enabled,
      cancelledAtMillis: null,
    );
    await store.upsertSubscription(updated);
    if (!enabled) {
      await _removeCalendarEventsOf(subscription);
      return updated;
    }
    final calendarId = updated.calendarId;
    if (calendarId == null) return updated;
    final snapshots = await _scopeSnapshotsOfSubscription(updated);
    await writeCalendarEvents(
      snapshots,
      calendarId: calendarId,
      alertMinutes: calendarAlertMinutesFor(
        updated.reminderRule,
        updated.leadMinutes,
      ),
    );
    return updated;
  }

  /// Turns the local reminders of a subscription on or off and changes the
  /// offset the user picked.
  ///
  /// The system calendar keeps its own state: the alert of an event is
  /// rewritten only when the offset really changed.
  Future<Subscription> setReminderEnabled(
    String subscriptionId, {
    required bool enabled,
    ReminderRule? rule,
    int? leadMinutes,
  }) async {
    final subscription = await store.subscription(subscriptionId);
    if (subscription == null) {
      throw StateError('订阅不存在：$subscriptionId');
    }
    final updated = subscription.copyWith(
      reminderEnabled: enabled,
      reminderRule: rule,
      leadMinutes: leadMinutes,
      cancelledAtMillis: null,
    );
    await store.upsertSubscription(updated);
    final snapshots = await _scopeSnapshotsOfSubscription(updated);
    if (!enabled) {
      await _cancelRemindersOf(subscription);
      return updated;
    }
    await scheduleReminders(
      snapshots,
      rule: updated.reminderRule,
      leadMinutes: updated.leadMinutes,
    );
    return updated;
  }

  /// Removes the system calendar events a subscription created.
  Future<void> _removeCalendarEventsOf(Subscription subscription) async {
    final required = await store.subscriptionEventIds(
      subscription.subscriptionId,
    );
    final links = await store.calendarEventLinks();
    final byId = {for (final link in links) link.internalEventId: link};
    final eventIds = <int>[];
    final obsolete = <String>[];
    for (final eventId in required) {
      final link = byId[eventId];
      if (link == null) continue;
      if (link.customAppPackage != appPackage) continue;
      final systemEventId = link.systemEventId;
      if (systemEventId == null) continue;
      final others = await store.subscriptionsRequiring(eventId);
      if (others.any((id) => id != subscription.subscriptionId)) continue;
      eventIds.add(systemEventId);
      obsolete.add(eventId);
    }
    if (eventIds.isNotEmpty) {
      await gateway.deleteEvents(eventIds);
    }
    for (final eventId in obsolete) {
      await store.deleteCalendarEventLink(eventId);
    }
    await store.unlinkSubscriptionEvent(
      subscription.subscriptionId,
      required,
    );
  }

  /// Whether another subscription still owns the local alarm of a session.
  ///
  /// A session can be covered by several subscriptions, for example a season
  /// subscription and a single-session subscription. The alarm belongs to the
  /// user as long as at least one other subscription that keeps the local
  /// reminder still requires the session. A subscription that only mirrors
  /// the schedule into the system calendar owns no alarm, so it must not keep
  /// one alive.
  Future<bool> _anotherSubscriptionKeepsReminder(
    String internalEventId,
    String subscriptionId,
  ) async {
    final others = await store.subscriptionsRequiring(internalEventId);
    for (final id in others) {
      if (id == subscriptionId) continue;
      final subscription = await store.subscription(id);
      if (subscription == null || !subscription.isActive) continue;
      if (!subscription.reminderEnabled) continue;
      return true;
    }
    return false;
  }

  /// Cancels the local alarms of a subscription.
  Future<void> _cancelRemindersOf(Subscription subscription) async {
    final required = await store.subscriptionEventIds(
      subscription.subscriptionId,
    );
    final reminders = await store.reminders();
    final owned = <ReminderRecord>[];
    for (final reminder in reminders) {
      if (!required.contains(reminder.internalEventId)) continue;
      // A subscription that only mirrors the schedule into the system
      // calendar owns no alarm, so it must not keep one alive.
      final stillRequired = await _anotherSubscriptionKeepsReminder(
        reminder.internalEventId,
        subscription.subscriptionId,
      );
      if (stillRequired) continue;
      owned.add(reminder);
    }
    if (owned.isEmpty) return;
    await gateway.cancelReminders(
      owned.map((item) => item.reminderId).toList(growable: false),
    );
    for (final reminder in owned) {
      await store.deleteReminder(reminder.reminderId);
    }
  }

  /// Cancels the alarm of a reminder that is no longer valid.
  ///
  /// Only a reminder that is still in the [ReminderState.scheduled] state
  /// owns an armed alarm on the platform. The record is read before the
  /// expired state is written, so the alarm of a reminder that is already
  /// expired or already fired is left alone.
  ///
  /// A platform that refuses the cancellation leaves the record in the
  /// expired state and the alarm may stay armed on the platform. The next
  /// synchronisation does not try again: only a scheduled record owns an
  /// armed alarm, and the record is expired from here on.
  Future<void> _cancelExpiredAlarm(
    String reminderId, {
    ReminderRecord? record,
  }) async {
    final current = record ?? await store.reminder(reminderId);
    if (current == null) return;
    if (current.state != ReminderState.scheduled) return;
    try {
      await gateway.cancelReminders([reminderId]);
    } on CalendarPlatformException {
      // The platform refused the cancellation. The record still reports
      // the expired state, but the alarm may stay armed on the platform.
    }
  }

  /// Sessions that disappeared from the schedule source and wait for a
  /// decision from the user.
  Future<List<SessionSnapshot>> pendingReviewSessions({String? season}) async {
    final all = await store.sessionSnapshots(
      season: season,
      reviewState: SessionReviewState.pendingReview,
    );
    return all;
  }

  /// Keeps the calendar event of a session that disappeared from the source.
  ///
  /// The event stays untouched and the session is no longer reported.
  Future<void> keepDisappearedSession(String internalEventId) async {
    await store.setSessionReviewState(
      internalEventId,
      SessionReviewState.kept,
    );
    final link = await store.calendarEventLink(internalEventId);
    if (link == null) return;
    await store.upsertCalendarEventLink(
      link.copyWithStatus(
        CalendarSyncStatus.synced,
        syncedFingerprint: link.syncedFingerprint,
        lastError: null,
      ),
    );
  }

  /// Confirms that a session that disappeared from the source is really gone.
  ///
  /// Only the event created by this application is removed. The removal is
  /// refused by the platform when the ownership marker does not match.
  Future<void> confirmDisappearedCancellation(String internalEventId) async {
    final link = await store.calendarEventLink(internalEventId);
    if (link != null && link.customAppPackage == appPackage) {
      final systemEventId = link.systemEventId;
      if (systemEventId != null) {
        await gateway.deleteEvents([systemEventId]);
      }
      await store.deleteCalendarEventLink(internalEventId);
    }
    final reminders = await store.reminders();
    for (final reminder in reminders) {
      if (reminder.internalEventId != internalEventId) continue;
      await gateway.cancelReminders([reminder.reminderId]);
      await store.deleteReminder(reminder.reminderId);
    }
    await store.setSessionReviewState(
      internalEventId,
      SessionReviewState.cancelled,
    );
    final subscription = await _sessionSubscriptionFor(internalEventId);
    if (subscription != null) {
      await store.cancelSubscription(
        subscription.subscriptionId,
        atMillis: _now().toUtc().millisecondsSinceEpoch,
      );
    }
  }

  /// Resolves a conflict between the official schedule and a calendar event
  /// the user edited outside the app.
  Future<void> resolveConflict(
    String internalEventId,
    ConflictResolution resolution,
  ) async {
    final link = await store.calendarEventLink(internalEventId);
    final snapshot = await store.sessionSnapshot(internalEventId);
    if (link == null || snapshot == null) return;

    switch (resolution) {
      case ConflictResolution.keepUserEdit:
        final systemEventId = link.systemEventId;
        if (systemEventId == null) return;
        final records = await gateway.readEvents([systemEventId]);
        if (records.isNotEmpty) {
          await store.upsertCalendarEventLink(
            link.copyWithStatus(
              CalendarSyncStatus.edited,
              lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
              syncedFingerprint: _fingerprintOfRecord(records.first),
              lastError: null,
            ),
          );
        }
      case ConflictResolution.overwriteWithOfficial:
        if (!snapshot.hasExplicitTime || snapshot.utcStartMillis == null) return;
        final systemEventId = link.systemEventId;
        if (systemEventId == null) return;
        final draft = _draftOf(
          snapshot,
          link.calendarId,
          link.alertMinutes,
          systemEventId: systemEventId,
        );
        final results = await gateway.updateEvents([draft]);
        final result = results.isEmpty ? null : results.first;
        if (result == null || !result.success) return;
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.synced,
            lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
            syncedFingerprint: _fingerprintOf(draft),
            lastError: null,
          ),
        );
      case ConflictResolution.cancelSubscription:
        final subscription = await _sessionSubscriptionFor(internalEventId);
        if (subscription != null) {
          await cancelSubscription(subscription.subscriptionId);
        } else {
          final systemEventId = link.systemEventId;
          if (systemEventId != null) {
            await gateway.deleteEvents([systemEventId]);
          }
          await store.deleteCalendarEventLink(internalEventId);
        }
    }
  }

  /// Finds the subscription that owns one session.
  Future<Subscription?> _sessionSubscriptionFor(String internalEventId) async {
    final all = await store.subscriptions();
    for (final subscription in all) {
      if (subscription.scope == SubscriptionScope.session &&
          subscription.internalEventId == internalEventId) {
        return subscription;
      }
    }
    return null;
  }

  /// The target calendar of the subscriptions that require a session.
  Future<int> _calendarIdOf(List<String> subscriptionIds) async {
    for (final id in subscriptionIds) {
      final subscription = await store.subscription(id);
      final calendarId = subscription?.calendarId;
      if (calendarId != null) return calendarId;
    }
    return 0;
  }

  /// Writes sessions into the Android calendar.
  ///
  /// [alertMinutes] is the offset of the alert the calendar subsystem owns.
  /// The value is the same in the create path and in the update path, so an
  /// updated event never differs from a created one only in its alert. A
  /// negative value means the application writes no alert at all.
  Future<CalendarWriteOutcome> writeCalendarEvents(
    List<SessionSnapshot> snapshots, {
    required int calendarId,
    int alertMinutes = -1,
  }) async {
    final created = <String>[];
    final updated = <String>[];
    final skipped = <String>[];
    final conflicts = <String>[];
    final missing = <String>[];
    final failed = <String>[];

    for (final snapshot in snapshots) {
      if (!snapshot.hasExplicitTime || snapshot.utcStartMillis == null) {
        skipped.add(snapshot.internalEventId);
        continue;
      }
      final draft = _draftOf(snapshot, calendarId, alertMinutes);
      final link = await store.calendarEventLink(snapshot.internalEventId);
      if (link == null) {
        final results = await gateway.createEvents([draft]);
        final result = results.isEmpty ? null : results.first;
        final eventId = result?.systemEventId;
        if (result == null || !result.success || eventId == null) {
          failed.add(snapshot.internalEventId);
          // The system event id stays null: the event was never created, and
          // the next synchronisation creates it again.
          await store.upsertCalendarEventLink(
            CalendarEventLink.failed(
              internalEventId: snapshot.internalEventId,
              calendarId: calendarId,
              customAppPackage: appPackage,
              customAppUri: snapshot.internalEventId,
              lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
              lastError: result?.error ?? '写入系统日历失败',
            ),
          );
          continue;
        }
        await store.upsertCalendarEventLink(
          CalendarEventLink(
            internalEventId: snapshot.internalEventId,
            systemEventId: eventId,
            calendarId: calendarId,
            customAppPackage: appPackage,
            customAppUri: snapshot.internalEventId,
            lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
            syncedFingerprint: _fingerprintOf(draft),
            syncStatus: CalendarSyncStatus.synced,
            lastError: null,
            alertMinutes: alertMinutes,
            systemReminderId: result.systemReminderId,
          ),
        );
        created.add(snapshot.internalEventId);
        continue;
      }

      final records = link.systemEventId == null
          ? const <CalendarEventRecord>[]
          : await gateway.readEvents([link.systemEventId!]);
      if (records.isEmpty) {
        // The user deleted the event. Rebuild it instead of leaving a stale
        // mapping behind.
        final results = await gateway.createEvents([draft]);
        final result = results.isEmpty ? null : results.first;
        final eventId = result?.systemEventId;
        if (result == null || !result.success || eventId == null) {
          failed.add(snapshot.internalEventId);
          await store.upsertCalendarEventLink(
            link.copyWithStatus(
              CalendarSyncStatus.missing,
              systemEventId: null,
              calendarId: calendarId,
              lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
              syncedFingerprint: link.syncedFingerprint,
              lastError: result?.error,
            ),
          );
          missing.add(snapshot.internalEventId);
          continue;
        }
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.synced,
            systemEventId: eventId,
            systemReminderId: result.systemReminderId,
            customAppPackage: appPackage,
            customAppUri: snapshot.internalEventId,
            lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
            syncedFingerprint: _fingerprintOf(draft),
            lastError: null,
          ),
        );
        missing.add(snapshot.internalEventId);
        continue;
      }

      final record = records.first;
      final currentFingerprint = _fingerprintOfRecord(record);
      if (currentFingerprint != link.syncedFingerprint) {
        // The user edited the event. Never overwrite silently.
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.conflict,
            syncedFingerprint: link.syncedFingerprint,
            lastError: '系统日历事件已被手动修改',
          ),
        );
        conflicts.add(snapshot.internalEventId);
        continue;
      }

      final results = await gateway.updateEvents([
        _draftOf(
          snapshot,
          calendarId,
          alertMinutes,
          systemEventId: link.systemEventId,
          systemReminderId: link.systemReminderId,
        ),
      ]);
      final result = results.isEmpty ? null : results.first;
      if (result == null || !result.success) {
        failed.add(snapshot.internalEventId);
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.failed,
            lastError: result?.error ?? '更新系统日历事件失败',
          ),
        );
        continue;
      }
      await store.upsertCalendarEventLink(
        link.copyWithStatus(
          CalendarSyncStatus.synced,
          systemReminderId: result.systemReminderId,
          customAppPackage: appPackage,
          customAppUri: snapshot.internalEventId,
          lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
          syncedFingerprint: _fingerprintOf(draft),
          lastError: null,
        ),
      );
      updated.add(snapshot.internalEventId);
    }

    return CalendarWriteOutcome(
      created: created,
      updated: updated,
      skipped: skipped,
      conflicts: conflicts,
      missing: missing,
      failed: failed,
    );
  }

  /// Schedules local alarms for the given sessions.
  Future<ReminderScheduleOutcome> scheduleReminders(
    List<SessionSnapshot> snapshots, {
    required ReminderRule rule,
    required int leadMinutes,
  }) async {
    final scheduled = <String>[];
    final skipped = <String>[];
    final expired = <String>[];
    final failed = <String>[];
    final inexact = <String>[];
    final now = _now().toUtc().millisecondsSinceEpoch;

    final requests = <ReminderSchedule>[];
    final pending = <SessionSnapshot>[];

    for (final snapshot in snapshots) {
      if (!snapshot.hasExplicitTime || snapshot.utcStartMillis == null) {
        skipped.add(snapshot.internalEventId);
        continue;
      }
      final offset = rule == ReminderRule.leadMinutes
          ? Duration(minutes: leadMinutes)
          : Duration.zero;
      final trigger = snapshot.utcStartMillis! - offset.inMilliseconds;
      if (trigger <= now) {
        expired.add(snapshot.internalEventId);
        final reminderId = _reminderId(snapshot.internalEventId);
        // An alarm that was scheduled earlier is still armed on the
        // platform. It has to be cancelled, otherwise the platform fires
        // it right away and the user sees an overdue reminder.
        await _cancelExpiredAlarm(reminderId);
        await store.upsertReminder(
          ReminderRecord(
            reminderId: reminderId,
            internalEventId: snapshot.internalEventId,
            rule: rule,
            leadMinutes: leadMinutes,
            triggerUtcMillis: trigger,
            scheduleId: null,
            state: ReminderState.expired,
            lastResult: '触发时间已过，未安排提醒',
            lastAttemptMillis: now,
            updatedAtMillis: now,
          ),
        );
        continue;
      }
      requests.add(
        ReminderSchedule(
          reminderId: _reminderId(snapshot.internalEventId),
          triggerUtcMillis: trigger,
          title: snapshot.sessionLabel,
          body: '${snapshot.raceName} · ${snapshot.sessionLabel}',
          channelId: reminderChannelId,
        ),
      );
      pending.add(snapshot);
    }

    if (requests.isNotEmpty) {
      final results = await gateway.scheduleReminders(requests);
      for (var index = 0; index < requests.length; index++) {
        final request = requests[index];
        final snapshot = pending[index];
        final result = index < results.length ? results[index] : null;
        final ok = result != null && result.success;
        await store.upsertReminder(
          ReminderRecord(
            reminderId: request.reminderId,
            internalEventId: snapshot.internalEventId,
            rule: rule,
            leadMinutes: leadMinutes,
            triggerUtcMillis: request.triggerUtcMillis,
            scheduleId: result?.scheduleId,
            state: ok ? ReminderState.scheduled : ReminderState.failed,
            lastResult: ok
                ? (result.exact == true ? '已安排精确提醒' : '已安排非精确提醒，可能延迟')
                : (result?.error ?? '提醒安排失败'),
            lastAttemptMillis: now,
            updatedAtMillis: now,
          ),
        );
        if (!ok) {
          failed.add(snapshot.internalEventId);
          continue;
        }
        scheduled.add(snapshot.internalEventId);
        if (result.exact == false) {
          inexact.add(snapshot.internalEventId);
        }
      }
    }

    return ReminderScheduleOutcome(
      scheduled: scheduled,
      skipped: skipped,
      expired: expired,
      failed: failed,
      inexact: inexact,
    );
  }

  /// Marks one reminder as fired.
  ///
  /// The native layer reports the reminder id once the notification was
  /// posted. Only a scheduled record is advanced to [ReminderState.fired];
  /// a missing record or a record that already reached another state keeps
  /// its state and is not written again, so a repeated report never
  /// overwrites a final state.
  ///
  /// Returns true when the record was advanced.
  Future<bool> markReminderFired(String reminderId) async {
    final record = await store.reminder(reminderId);
    if (record == null) return false;
    if (record.state != ReminderState.scheduled) return false;
    final now = _now().toUtc().millisecondsSinceEpoch;
    await store.upsertReminder(
      record.copyWith(
        state: ReminderState.fired,
        lastResult: '提醒已触发',
        lastAttemptMillis: now,
        updatedAtMillis: now,
      ),
    );
    return true;
  }

  /// Re-schedules every reminder that is still in the future.
  ///
  /// Used after a device restart or a time zone change: the stored trigger
  /// times stay valid because they are UTC instants.
  Future<ReminderScheduleOutcome> reschedulePendingReminders() async {
    final now = _now().toUtc().millisecondsSinceEpoch;
    final records = await store.reminders(state: ReminderState.scheduled.storageValue);
    final requests = <ReminderSchedule>[];
    final pending = <ReminderRecord>[];
    final expired = <String>[];
    for (final record in records) {
      if (record.triggerUtcMillis <= now) {
        expired.add(record.internalEventId);
        // The record is still in the scheduled state, so the platform owns
        // an armed alarm for it. A trigger that has passed would fire that
        // alarm immediately, so it is cancelled first.
        await _cancelExpiredAlarm(record.reminderId, record: record);
        await store.upsertReminder(
          record.copyWith(
            state: ReminderState.expired,
            lastResult: '触发时间已过，未重新安排',
            updatedAtMillis: now,
          ),
        );
        continue;
      }
      final snapshot = await store.sessionSnapshot(record.internalEventId);
      requests.add(
        ReminderSchedule(
          reminderId: record.reminderId,
          triggerUtcMillis: record.triggerUtcMillis,
          title: snapshot?.sessionLabel ?? 'Apex Radio 赛事提醒',
          body: snapshot == null
              ? 'Apex Radio 赛事提醒'
              : '${snapshot.raceName} · ${snapshot.sessionLabel}',
          channelId: reminderChannelId,
        ),
      );
      pending.add(record);
    }

    final scheduled = <String>[];
    final failed = <String>[];
    final inexact = <String>[];
    if (requests.isNotEmpty) {
      final results = await gateway.scheduleReminders(requests);
      for (var index = 0; index < requests.length; index++) {
        final record = pending[index];
        final result = index < results.length ? results[index] : null;
        final ok = result != null && result.success;
        await store.upsertReminder(
          record.copyWith(
            scheduleId: result?.scheduleId,
            state: ok ? ReminderState.scheduled : ReminderState.failed,
            lastResult: ok
                ? (result.exact == true ? '已重新安排精确提醒' : '已重新安排非精确提醒，可能延迟')
                : (result?.error ?? '提醒重新安排失败'),
            lastAttemptMillis: now,
            updatedAtMillis: now,
          ),
        );
        if (ok) {
          scheduled.add(record.internalEventId);
          if (result.exact == false) inexact.add(record.internalEventId);
        } else {
          failed.add(record.internalEventId);
        }
      }
    }

    return ReminderScheduleOutcome(
      scheduled: scheduled,
      skipped: const [],
      expired: expired,
      failed: failed,
      inexact: inexact,
    );
  }

  /// Recomputes the trigger time of every local reminder that covers a
  /// session of the current schedule.
  ///
  /// A schedule change moves the start of a session, so the alarm of that
  /// session has to move with it. The offset the user picked is preserved:
  /// only the instant changes. A reminder whose trigger time did not change
  /// is left alone, so repeating a synchronisation never schedules an alarm
  /// a second time.
  ///
  /// The calendar subsystem and the reminder subsystem stay independent:
  /// the trigger time always follows the official schedule, even when the
  /// user kept their own version of the calendar event.
  Future<_ReminderReconcileOutcome> _reconcileReminders(
    List<SessionSnapshot> incoming,
  ) async {
    final now = _now().toUtc().millisecondsSinceEpoch;
    final rescheduled = <String>[];
    final expired = <String>[];
    final failed = <String>[];

    for (final snapshot in incoming) {
      if (!snapshot.hasExplicitTime || snapshot.utcStartMillis == null) {
        continue;
      }
      // Only a subscription that keeps the local reminder owns an alarm.
      // The owner list is sorted, so the first match decides the rule and
      // the result never depends on the order of the database rows.
      final owners = (await store.subscriptionsRequiring(
        snapshot.internalEventId,
      ))..sort();
      Subscription? owner;
      for (final id in owners) {
        final subscription = await store.subscription(id);
        if (subscription == null || !subscription.isActive) continue;
        if (!subscription.reminderEnabled) continue;
        owner = subscription;
        break;
      }
      if (owner == null) continue;

      final reminderId = _reminderId(snapshot.internalEventId);
      final record = await store.reminder(reminderId);
      // The rule that is already in force wins, so a later change of the
      // subscription never moves an alarm behind the back of the user.
      final rule = record?.rule ?? owner.reminderRule;
      final leadMinutes = record?.leadMinutes ?? owner.leadMinutes;
      final offset = rule == ReminderRule.leadMinutes
          ? Duration(minutes: leadMinutes)
          : Duration.zero;
      final trigger = snapshot.utcStartMillis! - offset.inMilliseconds;

      // An unchanged trigger of a reminder that is not in a failed state
      // needs no work at all. This keeps the synchronisation idempotent.
      final settled = record != null &&
          record.triggerUtcMillis == trigger &&
          record.state != ReminderState.failed;
      if (settled) continue;

      if (trigger <= now) {
        // The session moved to a time that has already passed. The old alarm
        // is cancelled, otherwise it would still fire for the previous
        // start of the session.
        await _cancelExpiredAlarm(reminderId, record: record);
        await store.upsertReminder(
          ReminderRecord(
            reminderId: reminderId,
            internalEventId: snapshot.internalEventId,
            rule: rule,
            leadMinutes: leadMinutes,
            triggerUtcMillis: trigger,
            scheduleId: null,
            state: ReminderState.expired,
            lastResult: '赛程变更后触发时间已过，未安排提醒',
            lastAttemptMillis: now,
            updatedAtMillis: now,
          ),
        );
        expired.add(snapshot.internalEventId);
        continue;
      }

      final request = ReminderSchedule(
        reminderId: reminderId,
        triggerUtcMillis: trigger,
        title: snapshot.sessionLabel,
        body: '${snapshot.raceName} · ${snapshot.sessionLabel}',
        channelId: reminderChannelId,
      );
      ReminderScheduleResult? result;
      try {
        final results = await gateway.scheduleReminders([request]);
        result = results.isEmpty ? null : results.first;
      } on CalendarPlatformException catch (error) {
        failed.add(snapshot.internalEventId);
        await store.upsertReminder(
          ReminderRecord(
            reminderId: reminderId,
            internalEventId: snapshot.internalEventId,
            rule: rule,
            leadMinutes: leadMinutes,
            triggerUtcMillis: trigger,
            scheduleId: null,
            state: ReminderState.failed,
            lastResult: error.message,
            lastAttemptMillis: now,
            updatedAtMillis: now,
          ),
        );
        continue;
      }
      final ok = result != null && result.success;
      await store.upsertReminder(
        ReminderRecord(
          reminderId: reminderId,
          internalEventId: snapshot.internalEventId,
          rule: rule,
          leadMinutes: leadMinutes,
          triggerUtcMillis: trigger,
          scheduleId: result?.scheduleId,
          state: ok ? ReminderState.scheduled : ReminderState.failed,
          lastResult: ok
              ? '赛程变更后已按新赛程重新安排提醒'
              : (result?.error ?? '提醒安排失败'),
          lastAttemptMillis: now,
          updatedAtMillis: now,
        ),
      );
      if (ok) {
        rescheduled.add(snapshot.internalEventId);
      } else {
        failed.add(snapshot.internalEventId);
      }
    }

    return _ReminderReconcileOutcome(
      rescheduled: rescheduled,
      expired: expired,
      failed: failed,
    );
  }

  /// Builds the snapshots of the sessions a scope covers.
  ///
  /// The sessions that already started are reported separately. The
  /// subscription flow leaves them out, because a past session cannot be
  /// reminded any more and its event would be a past entry in the system
  /// calendar.
  Future<({List<SessionSnapshot> kept, List<SessionSnapshot> skipped})>
      _scopeSnapshots(
    SubscriptionScope scope,
    SeasonData data,
    Race race,
    RaceSession? session,
  ) async {
    final now = _now().toUtc().millisecondsSinceEpoch;
    if (scope == SubscriptionScope.session && session != null) {
      final snapshot = _snapshotOf(
        data.season,
        race,
        session,
        data.sourceName,
        now,
      );
      await store.upsertSessionSnapshots([snapshot]);
      final start = snapshot.utcStartMillis;
      if (start != null && start <= now) {
        return (
          kept: const <SessionSnapshot>[],
          skipped: <SessionSnapshot>[snapshot],
        );
      }
      return (
        kept: <SessionSnapshot>[snapshot],
        skipped: const <SessionSnapshot>[],
      );
    }
    final snapshots = <SessionSnapshot>[];
    final fetchedAt = _now().toUtc().millisecondsSinceEpoch;
    final races = scope == SubscriptionScope.season ? data.races : [race];
    for (final item in races) {
      for (final itemSession in item.sessions) {
        snapshots.add(
          _snapshotOf(data.season, item, itemSession, data.sourceName, fetchedAt),
        );
      }
    }
    await store.upsertSessionSnapshots(snapshots);
    final kept = <SessionSnapshot>[];
    final skipped = <SessionSnapshot>[];
    for (final snapshot in snapshots) {
      final start = snapshot.utcStartMillis;
      if (start != null && start <= now) {
        skipped.add(snapshot);
      } else {
        kept.add(snapshot);
      }
    }
    return (kept: kept, skipped: skipped);
  }

  Future<List<SessionSnapshot>> _scopeSnapshotsOfSubscription(
    Subscription subscription,
  ) async {
    final all = await store.sessionSnapshots(season: subscription.season);
    return all
        .where((item) {
          switch (subscription.scope) {
            case SubscriptionScope.season:
              return true;
            case SubscriptionScope.race:
              return item.round == subscription.round;
            case SubscriptionScope.session:
              return item.internalEventId == subscription.internalEventId;
          }
        })
        .toList(growable: false);
  }

  Future<_EventSyncStatus> _writeCalendarEvent(
    SessionSnapshot snapshot,
    CalendarEventLink link, {
    bool forceWrite = true,
  }) async {
    if (!snapshot.hasExplicitTime || snapshot.utcStartMillis == null) {
      return _EventSyncStatus.skipped;
    }
    final draft = _draftOf(
      snapshot,
      link.calendarId,
      link.alertMinutes,
      systemEventId: link.systemEventId,
      systemReminderId: link.systemReminderId,
    );

    // A link without a system event never reached the calendar provider, or
    // the write failed. The event is created again, and the mapping keeps a
    // null system event id until the provider confirms it.
    if (link.systemEventId == null) {
      return await _createCalendarEvent(snapshot, link, draft);
    }

    final systemEventId = link.systemEventId!;
    final records = await gateway.readEvents([systemEventId]);
    if (records.isEmpty) {
      // The user deleted the event. Rebuild it instead of leaving a stale
      // mapping behind, and report the repair.
      final status = await _createCalendarEvent(snapshot, link, draft);
      if (status != _EventSyncStatus.created &&
          status != _EventSyncStatus.updated) {
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.missing,
            systemEventId: null,
            lastError: '系统日历事件已被删除，且重建失败',
          ),
        );
      }
      return _EventSyncStatus.missing;
    }
    if (_fingerprintOfRecord(records.first) != link.syncedFingerprint) {
      await store.upsertCalendarEventLink(
        link.copyWithStatus(
          CalendarSyncStatus.conflict,
          lastError: '系统日历事件已被手动修改',
        ),
      );
      return _EventSyncStatus.conflict;
    }
    if (!forceWrite) {
      // The schedule did not change and the system event still matches the
      // mapping. Writing it again would only repeat the same content.
      return _EventSyncStatus.unchanged;
    }
    final results = await gateway.updateEvents([draft]);
    final result = results.isEmpty ? null : results.first;
    if (result == null || !result.success) {
      await store.upsertCalendarEventLink(
        link.copyWithStatus(
          CalendarSyncStatus.failed,
          lastError: result?.error ?? '更新系统日历事件失败',
        ),
      );
      return _EventSyncStatus.failed;
    }
    await store.upsertCalendarEventLink(
      link.copyWithStatus(
        CalendarSyncStatus.synced,
        lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
        syncedFingerprint: _fingerprintOf(draft),
        lastError: null,
      ),
    );
    return _EventSyncStatus.updated;
  }

  /// Creates the system event of a session and records the mapping.
  ///
  /// The mapping is written with a null system event id when the provider
  /// refuses the write, so the next synchronisation creates the event again
  /// instead of treating the session as already written.
  Future<_EventSyncStatus> _createCalendarEvent(
    SessionSnapshot snapshot,
    CalendarEventLink link,
    CalendarEventDraft draft,
  ) async {
    // A previous attempt may have reached the calendar provider without
    // reaching the local database. The ownership markers of the application
    // find that event, so it is adopted instead of creating a second one.
    final orphan = await gateway.findEventByUri(snapshot.internalEventId);
    if (orphan != null) {
      final adopted = _draftOf(
        snapshot,
        link.calendarId,
        link.alertMinutes,
        systemEventId: orphan,
      );
      final results = await gateway.updateEvents([adopted]);
      final result = results.isEmpty ? null : results.first;
      if (result != null && result.success) {
        await store.upsertCalendarEventLink(
          link.copyWithStatus(
            CalendarSyncStatus.synced,
            systemEventId: orphan,
            systemReminderId: result.systemReminderId,
            customAppPackage: appPackage,
            customAppUri: snapshot.internalEventId,
            lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
            syncedFingerprint: _fingerprintOf(adopted),
            lastError: null,
          ),
        );
        return _EventSyncStatus.updated;
      }
    }
    final results = await gateway.createEvents([draft]);
    final result = results.isEmpty ? null : results.first;
    final eventId = result?.systemEventId;
    if (result == null || !result.success || eventId == null) {
      await store.upsertCalendarEventLink(
        link.copyWithStatus(
          CalendarSyncStatus.failed,
          systemEventId: null,
          lastError: result?.error ?? '写入系统日历失败',
        ),
      );
      return _EventSyncStatus.failed;
    }
    await store.upsertCalendarEventLink(
      link.copyWithStatus(
        CalendarSyncStatus.synced,
        systemEventId: eventId,
        systemReminderId: result.systemReminderId,
        customAppPackage: appPackage,
        customAppUri: snapshot.internalEventId,
        lastSyncedAtMillis: _now().toUtc().millisecondsSinceEpoch,
        syncedFingerprint: _fingerprintOf(draft),
        lastError: null,
      ),
    );
    return _EventSyncStatus.created;
  }

  CalendarEventDraft _draftOf(
    SessionSnapshot snapshot,
    int calendarId,
    int leadMinutes, {
    int? systemEventId,
    int? systemReminderId,
  }) => CalendarEventDraft(
    internalEventId: snapshot.internalEventId,
    calendarId: calendarId,
    systemEventId: systemEventId,
    systemReminderId: systemReminderId,
    title: '${snapshot.raceName} · ${snapshot.sessionLabel}',
    description: '来源：${snapshot.sourceName}',
    startUtcMillis: snapshot.utcStartMillis!,
    endUtcMillis: snapshot.utcEndMillis ?? snapshot.utcStartMillis!,
    hasExplicitEnd: snapshot.hasExplicitEnd,
    reminderMinutes: leadMinutes >= 0 ? [leadMinutes] : const [],
  );

  static String _fingerprintOf(CalendarEventDraft draft) =>
      calendarEventFingerprint(
        title: draft.title,
        startMillis: draft.startUtcMillis,
        endMillis: draft.endUtcMillis,
      );

  static String _fingerprintOfRecord(CalendarEventRecord record) =>
      calendarEventFingerprint(
        title: record.title,
        startMillis: record.startUtcMillis,
        endMillis: record.endUtcMillis,
      );

  /// The ids of the subscriptions that are active for a season.
  ///
  /// The subscription flow uses it to keep a scope that is already
  /// subscribed from being subscribed a second time: the user changes or
  /// cancels such a subscription in the management page.
  Future<Set<String>> activeSubscriptionIds({required String season}) async {
    final subscriptions = await store.subscriptions();
    return subscriptions
        .where((item) => item.season == season)
        .map((item) => item.subscriptionId)
        .toSet();
  }

  /// The identity of the subscription of a scope.
  ///
  /// The id is stable, so the same scope always maps to the same
  /// subscription. A cancelled subscription keeps its id, so a scope can be
  /// subscribed again after it was cancelled.
  String subscriptionIdFor({
    required SubscriptionScope scope,
    required String season,
    required Race race,
    RaceSession? session,
  }) => _subscriptionId(scope, season, race, session);

  /// The display name of a scope.
  static String _scopeLabel(
    SubscriptionScope scope,
    Race race,
    RaceSession? session,
  ) {
    return switch (scope) {
      SubscriptionScope.season => '整个赛季',
      SubscriptionScope.race => '第 ${race.round} 轮 · ${race.name}',
      SubscriptionScope.session => session?.name ?? '单个赛事环节',
    };
  }

  static String _subscriptionId(
    SubscriptionScope scope,
    String season,
    Race race,
    RaceSession? session,
  ) {
    switch (scope) {
      case SubscriptionScope.season:
        return 'sub:season:$season';
      case SubscriptionScope.race:
        return 'sub:race:$season:${race.round}';
      case SubscriptionScope.session:
        final key = session == null
            ? ''
            : '${race.round}:${session.sessionKey}';
        return 'sub:session:$season:$key';
    }
  }

  static String _reminderId(String internalEventId) => 'rem:$internalEventId';

  static String _outcomeMessage(
    Subscription subscription,
    CalendarWriteOutcome? calendar,
    ReminderScheduleOutcome? reminders, {
    List<String> skippedPastTitles = const <String>[],
    List<String> failedCalendarTitles = const <String>[],
    List<String> failedReminderTitles = const <String>[],
    bool wasExisting = false,
  }) {
    final parts = <String>[];
    if (wasExisting) {
      parts.add('已更新该范围的已有订阅');
    }
    if (skippedPastTitles.isNotEmpty) {
      parts.add('已跳过 ${skippedPastTitles.length} 个已开始或已结束的赛事环节');
    }
    if (calendar != null) {
      final written = calendar.created.length + calendar.updated.length;
      parts.add(
        '系统日历已写入 $written 个赛事环节'
        '（新增 ${calendar.created.length}、更新 ${calendar.updated.length}）',
      );
      if (calendar.skipped.isNotEmpty) {
        parts.add('${calendar.skipped.length} 个缺少明确时间未写入');
      }
      if (calendar.conflicts.isNotEmpty) {
        parts.add('${calendar.conflicts.length} 个存在冲突待确认');
      }
      if (calendar.failed.isNotEmpty) {
        parts.add(
          '${calendar.failed.length} 个写入失败'
          '${failedCalendarTitles.isEmpty ? '' : '：${failedCalendarTitles.join('、')}'}',
        );
      }
    }
    if (reminders != null) {
      parts.add('本地提醒已安排 ${reminders.scheduled.length} 个');
      if (reminders.expired.isNotEmpty) {
        parts.add('${reminders.expired.length} 个触发时间已过未安排');
      }
      if (reminders.failed.isNotEmpty) {
        parts.add(
          '${reminders.failed.length} 个提醒安排失败'
          '${failedReminderTitles.isEmpty ? '' : '：${failedReminderTitles.join('、')}'}',
        );
      }
      if (reminders.inexact.isNotEmpty) {
        parts.add('部分提醒为非精确闹钟，可能延迟');
      }
    }
    if (parts.isEmpty) {
      parts.add(
        subscription.calendarEnabled || subscription.reminderEnabled
            ? '订阅已保存'
            : '订阅已保存，未开启日历或提醒',
      );
    }
    return parts.join('；');
  }
}

/// Result of moving the local reminders onto the current schedule.
class _ReminderReconcileOutcome {
  const _ReminderReconcileOutcome({
    required this.rescheduled,
    required this.expired,
    required this.failed,
  });

  /// Sessions whose alarm was moved onto the new start of the session.
  final List<String> rescheduled;

  /// Sessions whose alarm lost its trigger time, because the new start of
  /// the session is already in the past.
  final List<String> expired;

  /// Sessions whose alarm could not be moved.
  final List<String> failed;
}

/// Result of updating one calendar event during a schedule synchronisation.
enum _EventSyncStatus {
  updated,
  created,
  conflict,
  missing,
  failed,
  skipped,

  /// The schedule did not change and the system event still matches the
  /// mapping, so nothing had to be written.
  unchanged,
}
