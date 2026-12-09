import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake native side of the calendar and reminder channels.
///
/// The fake is installed on the real [MethodChannel]s, so the tests exercise
/// the production [CalendarGateway] translation code as well.
class FakeCalendarPlatform {
  FakeCalendarPlatform({
    this.calendarRead = true,
    this.calendarWrite = true,
    this.notifications = true,
    this.exactAlarms = true,
  });

  static const MethodChannel calendarChannel =
      MethodChannel('dev.apexradio.apex_radio/calendar');
  static const MethodChannel permissionChannel =
      MethodChannel('dev.apexradio.apex_radio/permissions');
  static const MethodChannel reminderChannel =
      MethodChannel('dev.apexradio.apex_radio/reminders');

  bool calendarRead;
  bool calendarWrite;
  bool notifications;
  bool exactAlarms;

  /// Permissions the app already asked for.
  final Set<String> requested = {};

  /// Permissions the user denied permanently. The system would not show a
  /// request dialog again, so the app has to use the system settings.
  final Set<String> permanentlyDenied = {};

  /// Permissions that were asked for and refused once.
  final Set<String> denied = {};

  /// Number of times the app opened the system settings.
  int settingsOpened = 0;

  /// Internal event ids whose creation must fail, used to simulate a batch
  /// that breaks in the middle.
  final Set<String> failCreateFor = {};

  /// Internal event ids whose update must fail.
  final Set<String> failUpdateFor = {};

  /// When true the next calendar request is refused by the user.
  bool denyCalendarRequest = false;

  /// When true the next notification request is refused by the user.
  bool denyNotificationRequest = false;

  /// Stored system events by their system id.
  final Map<int, Map<String, Object?>> events = {};

  /// Events created outside this application, used to prove that foreign
  /// events are never touched.
  final List<int> foreignEventIds = [];

  final List<Map<Object?, Object?>> created = [];

  /// System ids assigned to the events created through the fake.
  final List<int> createdEventIds = [];
  final List<Map<Object?, Object?>> updated = [];
  final List<int> deleted = [];
  final List<Map<Object?, Object?>> scheduled = [];
  final List<String> cancelled = [];

  /// Reminder ids whose cancellation the platform refuses.
  final Set<String> failCancelReminders = {};

  int _nextId = 1000;
  int _nextReminderId = 5000;

  void install() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(calendarChannel, _handleCalendar);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, _handlePermissions);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, _handleReminders);
  }

  void dispose() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(calendarChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, null);
  }

  /// Simulates the user editing an event outside the application.
  void editEvent(int eventId, {String? title, int? startUtcMillis}) {
    final event = events[eventId];
    if (event == null) return;
    if (title != null) event['title'] = title;
    if (startUtcMillis != null) event['startUtcMillis'] = startUtcMillis;
  }

  /// Simulates the user deleting an event outside the application.
  void removeEvent(int eventId) {
    events.remove(eventId);
  }

  Future<Object?> _handleCalendar(MethodCall call) async {
    if ((call.method == 'createEvents' ||
        call.method == 'updateEvents' ||
        call.method == 'deleteEvents') &&
        (!calendarRead || !calendarWrite)) {
      throw PlatformException(
        code: 'CALENDAR_PERMISSION',
        message: '缺少写入系统日历的权限。',
      );
    }
    switch (call.method) {
      case 'listCalendars':
        return <Map<String, Object?>>[
          {
            'id': 7,
            'displayName': '测试日历',
            'accountName': 'test@example.com',
            'accessLevel': 700,
            'isPrimary': true,
            'canWrite': true,
          },
        ];
      case 'createEvents':
        final results = <Map<String, Object?>>[];
        final drafts = (call.arguments as Map<Object?, Object?>)['events']
            as List<Object?>? ??
            const [];
        for (final raw in drafts) {
          final draft = raw as Map<Object?, Object?>;
          final internalId = draft['internalEventId'] as String? ?? '';
          if (failCreateFor.contains(internalId)) {
            results.add(<String, Object?>{
              'internalEventId': internalId,
              'success': false,
              'eventId': null,
              'error': '系统日历写入失败。',
            });
            continue;
          }
          final id = _nextId++;
          events[id] = <String, Object?>{
            'eventId': id,
            'calendarId': draft['calendarId'],
            'title': draft['title'],
            'startUtcMillis': draft['startUtcMillis'],
            'endUtcMillis': draft['endUtcMillis'],
            'reminderMinutes': draft['reminderMinutes'],
            'customAppPackage': 'dev.apexradio.apex_radio',
            'customAppUri': internalId,
          };
          created.add(draft);
          createdEventIds.add(id);
          results.add(<String, Object?>{
            'internalEventId': internalId,
            'success': true,
            'eventId': id,
            'error': null,
          });
        }
        return results;
      case 'updateEvents':
        final results = <Map<String, Object?>>[];
        final drafts = (call.arguments as Map<Object?, Object?>)['events']
            as List<Object?>? ??
            const [];
        for (final raw in drafts) {
          final draft = raw as Map<Object?, Object?>;
          final internalId = draft['internalEventId'] as String? ?? '';
          final eventId = (draft['eventId'] as num?)?.toInt();
          final stored = eventId == null ? null : events[eventId];
          if (failUpdateFor.contains(internalId)) {
            results.add(<String, Object?>{
              'internalEventId': internalId,
              'success': false,
              'eventId': null,
              'error': '系统日历更新失败。',
            });
            continue;
          }
          if (stored == null) {
            results.add(<String, Object?>{
              'internalEventId': internalId,
              'success': false,
              'eventId': null,
              'error': '系统日历中未找到该事件。',
            });
            continue;
          }
          stored['title'] = draft['title'];
          stored['startUtcMillis'] = draft['startUtcMillis'];
          stored['endUtcMillis'] = draft['endUtcMillis'];
          final reminderId = draft['reminderId'] as num?;
          if (reminderId != null) {
            stored['reminderId'] = reminderId.toInt();
          } else {
            stored['reminderId'] = _nextReminderId++;
          }
          stored['reminderMinutes'] = draft['reminderMinutes'];
          updated.add(draft);
          results.add(<String, Object?>{
            'internalEventId': internalId,
            'success': true,
            'eventId': eventId,
            'error': null,
          });
        }
        return results;
      case 'readEvents':
        final ids = (call.arguments as Map<Object?, Object?>)['eventIds']
            as List<Object?>? ??
            const [];
        final records = <Map<String, Object?>>[];
        for (final raw in ids) {
          final id = (raw as num?)?.toInt();
          if (id == null) continue;
          final event = events[id];
          if (event == null) continue;
          records.add(event);
        }
        return records;
      case 'deleteEvents':
        final ids = (call.arguments as Map<Object?, Object?>)['eventIds']
            as List<Object?>? ??
            const [];
        final results = <Map<String, Object?>>[];
        for (final raw in ids) {
          final id = (raw as num?)?.toInt();
          if (id == null) continue;
          final event = events[id];
          final owned = event != null &&
              event['customAppPackage'] == 'dev.apexradio.apex_radio';
          if (owned) {
            events.remove(id);
            deleted.add(id);
          }
          results.add(<String, Object?>{
            'internalEventId': event?['customAppUri'] as String? ?? '',
            'success': owned,
            'eventId': id,
            'error': owned ? null : '该事件不是本应用创建的，已保留。',
          });
        }
        return results;
      case 'findEventByUri':
        final uri = (call.arguments as Map<Object?, Object?>)['uri'] as String?;
        for (final entry in events.entries) {
          if (entry.value['customAppUri'] == uri) {
            return <String, Object?>{'eventId': entry.key};
          }
        }
        return <String, Object?>{'eventId': null};
      default:
        throw MissingPluginException();
    }
  }

  Future<Object?> _handlePermissions(MethodCall call) async {
    switch (call.method) {
      case 'checkPermissions':
        return <String, Object?>{
          'calendarRead': _state('calendarRead', calendarRead),
          'calendarWrite': _state('calendarWrite', calendarWrite),
          'notifications': _state('notifications', notifications),
          'canScheduleExactAlarms': exactAlarms,
        };
      case 'canScheduleExactAlarms':
        return <String, Object?>{'granted': exactAlarms};
      case 'requestCalendarPermission':
        if (permanentlyDenied.contains('calendarRead') ||
            permanentlyDenied.contains('calendarWrite')) {
          return <String, Object?>{
            'granted': false,
            'needsSettings': true,
          };
        }
        requested.add('calendarRead');
        requested.add('calendarWrite');
        if (denyCalendarRequest) {
          denied.add('calendarRead');
          denied.add('calendarWrite');
          calendarRead = false;
          calendarWrite = false;
          return <String, Object?>{'granted': false};
        }
        calendarRead = true;
        calendarWrite = true;
        denied.remove('calendarRead');
        denied.remove('calendarWrite');
        return <String, Object?>{'granted': true};
      case 'requestNotificationPermission':
        if (permanentlyDenied.contains('notifications')) {
          return <String, Object?>{
            'granted': false,
            'needsSettings': true,
          };
        }
        requested.add('notifications');
        if (denyNotificationRequest) {
          denied.add('notifications');
          notifications = false;
          return <String, Object?>{'granted': false};
        }
        notifications = true;
        denied.remove('notifications');
        return <String, Object?>{'granted': true};
      case 'requestExactAlarmPermission':
        exactAlarms = true;
        return <String, Object?>{'granted': true};
      case 'openAppSettings':
        settingsOpened++;
        return true;
      default:
        throw MissingPluginException();
    }
  }

  /// Builds the state payload of one permission.
  Map<String, Object?> _state(String key, bool granted) {
    if (granted) {
      return <String, Object?>{
        'granted': true,
        'requested': requested.contains(key),
        'canAskAgain': true,
      };
    }
    if (permanentlyDenied.contains(key)) {
      return <String, Object?>{
        'granted': false,
        'requested': true,
        'canAskAgain': false,
      };
    }
    if (denied.contains(key)) {
      return <String, Object?>{
        'granted': false,
        'requested': true,
        'canAskAgain': true,
      };
    }
    return <String, Object?>{
      'granted': false,
      'requested': requested.contains(key),
      'canAskAgain': true,
    };
  }

  Future<Object?> _handleReminders(MethodCall call) async {
    switch (call.method) {
      case 'scheduleReminders':
        final items = (call.arguments as Map<Object?, Object?>)['reminders']
                as List<Object?>? ??
            const [];
        final results = <Map<String, Object?>>[];
        for (final raw in items) {
          final item = raw as Map<Object?, Object?>;
          scheduled.add(item);
          results.add(<String, Object?>{
            'reminderId': item['reminderId'],
            'success': true,
            'exact': exactAlarms,
            'scheduleId': item['reminderId'],
            'error': null,
          });
        }
        return results;
      case 'cancelReminders':
        final ids = (call.arguments as Map<Object?, Object?>)['reminderIds']
                as List<Object?>? ??
            const [];
        for (final raw in ids) {
          final id = raw as String? ?? '';
          cancelled.add(id);
          if (failCancelReminders.contains(id)) {
            throw PlatformException(
              code: 'REMINDER_CANCEL_FAILED',
              message: '系统拒绝取消提醒。',
            );
          }
        }
        return true;
      default:
        throw MissingPluginException();
    }
  }
}
