import 'package:apex_radio/data/app_store.dart';
import 'package:apex_radio/domain/calendar.dart';

/// In-memory [AppStore] used by the calendar and reminder tests.
///
/// It mirrors the semantics of the sqflite implementation: primary keys are
/// unique, subscriptions are idempotent per scope, and transactions behave
/// atomically.
class MemoryAppStore implements AppStore {
  final Map<String, SessionSnapshot> snapshots = {};
  final Map<String, Subscription> subscriptionRows = {};
  final Map<String, CalendarEventLink> links = {};
  final Map<String, ReminderRecord> reminderRows = {};
  final Map<String, Set<String>> subscriptionEvents = {};
  final List<SyncRun> runs = [];
  int _nextRunId = 1;
  int transactionCount = 0;

  @override
  Future<void> open() async {}

  @override
  Future<void> close() async {}

  @override
  Future<T> transaction<T>(Future<T> Function() action) async {
    transactionCount++;
    return action();
  }

  @override
  Future<void> upsertSessionSnapshots(List<SessionSnapshot> rows) async {
    for (final row in rows) {
      snapshots[row.internalEventId] = row;
    }
  }

  @override
  Future<List<SessionSnapshot>> sessionSnapshots({
    String? season,
    SessionReviewState? reviewState,
  }) async {
    final values = snapshots.values
        .where(
          (item) =>
              (season == null || item.season == season) &&
              (reviewState == null || item.reviewState == reviewState),
        )
        .toList()
      ..sort((a, b) {
        final round = a.round.compareTo(b.round);
        if (round != 0) return round;
        return a.sessionKey.compareTo(b.sessionKey);
      });
    return values;
  }

  @override
  Future<SessionSnapshot?> sessionSnapshot(String internalEventId) async =>
      snapshots[internalEventId];

  @override
  Future<void> markSessionsForReview(List<String> internalEventIds) async {
    for (final id in internalEventIds) {
      final existing = snapshots[id];
      if (existing == null) continue;
      snapshots[id] = _withReviewState(existing, SessionReviewState.pendingReview);
    }
  }

  @override
  Future<void> setSessionReviewState(
    String internalEventId,
    SessionReviewState reviewState,
  ) async {
    final existing = snapshots[internalEventId];
    if (existing == null) return;
    snapshots[internalEventId] = _withReviewState(existing, reviewState);
  }

  static SessionSnapshot _withReviewState(
    SessionSnapshot snapshot,
    SessionReviewState state,
  ) => SessionSnapshot(
    internalEventId: snapshot.internalEventId,
    season: snapshot.season,
    round: snapshot.round,
    sessionKey: snapshot.sessionKey,
    sessionLabel: snapshot.sessionLabel,
    raceName: snapshot.raceName,
    circuitId: snapshot.circuitId,
    utcStartMillis: snapshot.utcStartMillis,
    hasExplicitTime: snapshot.hasExplicitTime,
    utcEndMillis: snapshot.utcEndMillis,
    hasExplicitEnd: snapshot.hasExplicitEnd,
    tzName: snapshot.tzName,
    dateText: snapshot.dateText,
    sourceName: snapshot.sourceName,
    dataVersion: snapshot.dataVersion,
    fetchedAtMillis: snapshot.fetchedAtMillis,
    reviewState: state,
  );

  @override
  Future<Subscription> upsertSubscription(Subscription subscription) async {
    subscriptionRows[subscription.subscriptionId] = subscription;
    return subscription;
  }

  @override
  Future<List<Subscription>> subscriptions({
    bool includeCancelled = false,
  }) async {
    final values = subscriptionRows.values
        .where((item) => includeCancelled || item.isActive)
        .toList()
      ..sort((a, b) => a.subscriptionId.compareTo(b.subscriptionId));
    return values;
  }

  @override
  Future<Subscription?> subscription(String subscriptionId) async =>
      subscriptionRows[subscriptionId];

  @override
  Future<void> cancelSubscription(
    String subscriptionId, {
    required int atMillis,
  }) async {
    final existing = subscriptionRows[subscriptionId];
    if (existing == null) return;
    subscriptionRows[subscriptionId] = Subscription(
      subscriptionId: existing.subscriptionId,
      scope: existing.scope,
      internalEventId: existing.internalEventId,
      season: existing.season,
      round: existing.round,
      calendarId: existing.calendarId,
      calendarEnabled: existing.calendarEnabled,
      reminderEnabled: existing.reminderEnabled,
      leadMinutes: existing.leadMinutes,
      createdAtMillis: existing.createdAtMillis,
      cancelledAtMillis: atMillis,
    );
  }

  @override
  Future<void> upsertCalendarEventLink(CalendarEventLink link) async {
    links[link.internalEventId] = link;
  }

  @override
  Future<CalendarEventLink?> calendarEventLink(String internalEventId) async =>
      links[internalEventId];

  @override
  Future<List<CalendarEventLink>> calendarEventLinks() async {
    final values = links.values.toList()
      ..sort((a, b) => a.internalEventId.compareTo(b.internalEventId));
    return values;
  }

  @override
  Future<void> deleteCalendarEventLink(String internalEventId) async {
    links.remove(internalEventId);
  }

  @override
  Future<void> linkSubscriptionEvent(
    String subscriptionId,
    String internalEventId,
  ) async {
    subscriptionEvents
        .putIfAbsent(subscriptionId, () => <String>{}).add(internalEventId);
  }

  @override
  Future<List<String>> subscriptionEventIds(String subscriptionId) async {
    final ids = subscriptionEvents[subscriptionId] ?? <String>{};
    return ids.toList()..sort();
  }

  @override
  Future<List<String>> subscriptionsRequiring(String internalEventId) async {
    final result = <String>[];
    for (final entry in subscriptionEvents.entries) {
      if (!entry.value.contains(internalEventId)) continue;
      final subscription = subscriptionRows[entry.key];
      if (subscription == null || !subscription.isActive) continue;
      result.add(entry.key);
    }
    return result..sort();
  }

  @override
  Future<void> unlinkSubscriptionEvent(
    String subscriptionId,
    List<String> internalEventIds,
  ) async {
    final ids = subscriptionEvents[subscriptionId];
    if (ids == null) return;
    ids.removeAll(internalEventIds);
  }

  @override
  Future<void> upsertReminder(ReminderRecord reminder) async {
    reminderRows[reminder.reminderId] = reminder;
  }

  @override
  Future<ReminderRecord?> reminder(String reminderId) async =>
      reminderRows[reminderId];

  @override
  Future<List<ReminderRecord>> reminders({String? state}) async {
    final values = reminderRows.values
        .where((item) => state == null || item.state.storageValue == state)
        .toList()
      ..sort((a, b) => a.triggerUtcMillis.compareTo(b.triggerUtcMillis));
    return values;
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    reminderRows.remove(reminderId);
  }

  @override
  Future<int> recordSyncRun({
    required int startedAtMillis,
    required String sourceName,
    required int changedCount,
    String? note,
  }) async {
    final run = SyncRun(
      runId: _nextRunId++,
      startedAtMillis: startedAtMillis,
      sourceName: sourceName,
      changedCount: changedCount,
      note: note,
    );
    runs.add(run);
    return run.runId;
  }

  @override
  Future<List<SyncRun>> syncRuns({int limit = 20}) async {
    final values = runs.reversed.take(limit).toList();
    return values;
  }
}
