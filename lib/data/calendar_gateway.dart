import 'package:flutter/services.dart';

import '../domain/calendar.dart';

/// Raised when the Android platform layer refuses or fails an operation.
class CalendarPlatformException implements Exception {
  const CalendarPlatformException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// Thin wrapper around the native calendar and reminder channels.
///
/// The native side owns every permission check and every system API call, so
/// the Dart layer never talks to Android directly.
class CalendarGateway {
  CalendarGateway({
    MethodChannel? calendarChannel,
    MethodChannel? permissionChannel,
    MethodChannel? reminderChannel,
  }) : _calendar = calendarChannel ?? const MethodChannel(calendarChannelName),
       _permissions =
           permissionChannel ?? const MethodChannel(permissionChannelName),
       _reminders = reminderChannel ?? const MethodChannel(reminderChannelName) {
    // The native layer reports fired reminders on the reminder channel.
    _reminders.setMethodCallHandler(_handleReminderEvent);
  }

  static const calendarChannelName = 'dev.apexradio.apex_radio/calendar';
  static const permissionChannelName = 'dev.apexradio.apex_radio/permissions';
  static const reminderChannelName = 'dev.apexradio.apex_radio/reminders';

  final MethodChannel _calendar;
  final MethodChannel _permissions;
  final MethodChannel _reminders;

  /// Method the native layer uses to report that a reminder has fired.
  static const reminderFiredMethod = 'onReminderFired';

  /// Called when the native layer reports that a reminder notification was
  /// posted.
  ///
  /// The native layer sends [reminderFiredMethod] with the reminder id. The
  /// calendar service advances the matching reminder row to
  /// [ReminderState.fired].
  Future<void> Function(String reminderId)? onReminderFired;

  Future<List<CalendarTarget>> listCalendars() async {
    final raw = await _invokeList(_calendar, 'listCalendars');
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(
          (item) => CalendarTarget(
            id: (item['id'] as num?)?.toInt() ?? 0,
            displayName: item['displayName'] as String? ?? '',
            accountName: item['accountName'] as String? ?? '',
            accessLevel: (item['accessLevel'] as num?)?.toInt() ?? 0,
            isPrimary: item['isPrimary'] == true,
            canWrite: item['canWrite'] == true,
          ),
        )
        .toList(growable: false);
  }

  Future<List<CalendarOperationResult>> createEvents(
    List<CalendarEventDraft> drafts,
  ) async {
    if (drafts.isEmpty) return const [];
    final raw = await _invokeList(_calendar, 'createEvents', {
      'events': drafts.map(_draftToMap).toList(growable: false),
    });
    return _resultsFrom(raw);
  }

  Future<List<CalendarOperationResult>> updateEvents(
    List<CalendarEventDraft> drafts,
  ) async {
    if (drafts.isEmpty) return const [];
    final raw = await _invokeList(_calendar, 'updateEvents', {
      'events': drafts.map(_draftToMap).toList(growable: false),
    });
    return _resultsFrom(raw);
  }

  /// Finds the event this application created for an internal id.
  ///
  /// The lookup uses the ownership markers of the application, never the
  /// title or the time of the event. It lets the application recover from a
  /// write that reached the calendar provider but never reached the local
  /// database, instead of creating a second event.
  Future<int?> findEventByUri(String internalEventId) async {
    final raw = await _invokeMap(
      _calendar,
      'findEventByUri',
      {'uri': internalEventId},
    );
    return (raw['eventId'] as num?)?.toInt();
  }

  Future<List<CalendarEventRecord>> readEvents(List<int> systemEventIds) async {
    if (systemEventIds.isEmpty) return const [];
    final raw = await _invokeList(_calendar, 'readEvents', {
      'eventIds': systemEventIds,
    });
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(
          (item) => CalendarEventRecord(
            systemEventId: (item['eventId'] as num?)?.toInt() ?? 0,
            calendarId: (item['calendarId'] as num?)?.toInt() ?? 0,
            title: item['title'] as String? ?? '',
            startUtcMillis: (item['startUtcMillis'] as num?)?.toInt() ?? 0,
            endUtcMillis: (item['endUtcMillis'] as num?)?.toInt() ?? 0,
            reminderMinutes: (item['reminderMinutes'] as List<Object?>? ?? const [])
                .whereType<num>()
                .map((value) => value.toInt())
                .toList(growable: false),
            customAppPackage: item['customAppPackage'] as String?,
            customAppUri: item['customAppUri'] as String?,
          ),
        )
        .toList(growable: false);
  }

  /// Deletes events by their system id.
  ///
  /// The native side refuses to delete an event whose `CUSTOM_APP_PACKAGE`
  /// does not belong to this application, so a stale mapping can never remove
  /// an event the user owns.
  Future<List<CalendarOperationResult>> deleteEvents(
    List<int> systemEventIds,
  ) async {
    if (systemEventIds.isEmpty) return const [];
    final raw = await _invokeList(_calendar, 'deleteEvents', {
      'eventIds': systemEventIds,
    });
    return _resultsFrom(raw);
  }

  Future<PlatformCapabilities> capabilities() async {
    final raw = await _invokeMap(_permissions, 'checkPermissions');
    return PlatformCapabilities(
      calendarRead: _statusOf(raw['calendarRead']),
      calendarWrite: _statusOf(raw['calendarWrite']),
      notifications: _statusOf(raw['notifications']),
      canScheduleExactAlarms: raw['canScheduleExactAlarms'] == true,
    );
  }

  /// Asks the system for the calendar permissions.
  ///
  /// The result reports whether the request was granted and whether the user
  /// has to use the system settings instead.
  Future<PermissionRequestResult> requestCalendarPermission() async {
    final raw = await _invokeMap(_permissions, 'requestCalendarPermission');
    return PermissionRequestResult(
      granted: raw['granted'] == true,
      needsSettings: raw['needsSettings'] == true,
    );
  }

  Future<PermissionRequestResult> requestNotificationPermission() async {
    final raw = await _invokeMap(_permissions, 'requestNotificationPermission');
    return PermissionRequestResult(
      granted: raw['granted'] == true,
      needsSettings: raw['needsSettings'] == true,
    );
  }

  Future<bool> requestExactAlarmPermission() async {
    final raw = await _invokeMap(_permissions, 'requestExactAlarmPermission');
    return raw['granted'] == true;
  }

  /// Opens the application details page in the system settings.
  Future<void> openAppSettings() async {
    await _invokeMap(_permissions, 'openAppSettings');
  }

  static PermissionStatus _statusOf(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return const PermissionStatus.notRequested();
    }
    final granted = raw['granted'] == true;
    final requested = raw['requested'] == true;
    final canAskAgain = raw['canAskAgain'] != false;
    return PermissionStatus(
      state: PermissionState.fromPlatform(
        granted: granted,
        requested: requested,
        canAskAgain: canAskAgain,
      ),
      canAskAgain: canAskAgain,
    );
  }

  Future<bool> canScheduleExactAlarms() async {
    final raw = await _invokeMap(_permissions, 'canScheduleExactAlarms');
    return raw['granted'] == true;
  }

  Future<List<ReminderScheduleResult>> scheduleReminders(
    List<ReminderSchedule> schedules,
  ) async {
    if (schedules.isEmpty) return const [];
    final raw = await _invokeList(_reminders, 'scheduleReminders', {
      'reminders': schedules
          .map(
            (item) => <String, Object?>{
              'reminderId': item.reminderId,
              'triggerUtcMillis': item.triggerUtcMillis,
              'title': item.title,
              'body': item.body,
              'channelId': item.channelId,
            },
          )
          .toList(growable: false),
    });
    return raw
        .whereType<Map<Object?, Object?>>()
        .map(
          (item) => ReminderScheduleResult(
            reminderId: item['reminderId'] as String? ?? '',
            success: item['success'] == true,
            exact: item['exact'] == true,
            scheduleId: item['scheduleId'] as String?,
            error: item['error'] as String?,
          ),
        )
        .toList(growable: false);
  }

  Future<void> cancelReminders(List<String> reminderIds) async {
    if (reminderIds.isEmpty) return;
    await _invokeMap(_reminders, 'cancelReminders', {
      'reminderIds': reminderIds,
    });
  }

  /// Handles the methods the native layer sends to the Dart layer.
  ///
  /// Only [reminderFiredMethod] is defined today. Any other method is
  /// answered as unimplemented so the native layer can tell the difference
  /// between a method this version knows and a method it does not.
  Future<Object?> _handleReminderEvent(MethodCall call) async {
    if (call.method != reminderFiredMethod) {
      throw MissingPluginException();
    }
    final arguments = call.arguments;
    final reminderId = arguments is Map<Object?, Object?>
        ? arguments['reminderId'] as String?
        : null;
    if (reminderId == null || reminderId.isEmpty) return null;
    final handler = onReminderFired;
    if (handler == null) return null;
    await handler(reminderId);
    return null;
  }

  Future<Map<String, Object?>> _invokeMap(
    MethodChannel channel,
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      final raw = await channel.invokeMethod<Object?>(method, arguments);
      if (raw is Map<Object?, Object?>) {
        return raw.cast<String, Object?>();
      }
      return const {};
    } on PlatformException catch (error) {
      throw CalendarPlatformException(
        error.message ?? '系统日历操作失败。',
        error,
      );
    } on MissingPluginException catch (error) {
      throw CalendarPlatformException('当前设备不支持系统日历功能。', error);
    }
  }

  Future<List<Object?>> _invokeList(
    MethodChannel channel,
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      final raw = await channel.invokeMethod<Object?>(method, arguments);
      if (raw is List<Object?>) return raw;
      return const [];
    } on PlatformException catch (error) {
      throw CalendarPlatformException(
        error.message ?? '系统日历操作失败。',
        error,
      );
    } on MissingPluginException catch (error) {
      throw CalendarPlatformException('当前设备不支持系统日历功能。', error);
    }
  }

  static List<CalendarOperationResult> _resultsFrom(List<Object?> raw) =>
      raw
          .whereType<Map<Object?, Object?>>()
          .map(
            (item) => CalendarOperationResult(
              internalEventId: item['internalEventId'] as String? ?? '',
              success: item['success'] == true,
              systemEventId: (item['eventId'] as num?)?.toInt(),
              systemReminderId: (item['reminderId'] as num?)?.toInt(),
              error: item['error'] as String?,
            ),
          )
          .toList(growable: false);

  static Map<String, Object?> _draftToMap(CalendarEventDraft draft) => {
    'internalEventId': draft.internalEventId,
    'calendarId': draft.calendarId,
    'eventId': draft.systemEventId,
    'reminderId': draft.systemReminderId,
    'title': draft.title,
    'description': draft.description,
    'startUtcMillis': draft.startUtcMillis,
    'endUtcMillis': draft.endUtcMillis,
    'reminderMinutes': draft.reminderMinutes,
  };
}
