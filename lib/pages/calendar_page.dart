import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/calendar_gateway.dart';
import '../data/calendar_service.dart';
import '../data/schedule_controller.dart';
import '../data/sqflite_app_store.dart';
import '../domain/race.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/data_states.dart';
import '../theme/apex_spacing.dart';
import 'calendar_subscribe_sheet.dart';
import 'permission_settings_page.dart';
import 'subscribe_dialogs.dart';
import 'subscription_manage_page.dart';

/// Hub page of the calendar and reminder feature.
///
/// The page keeps three things only: the schedule, the entry to subscribe and
/// the state of the current subscriptions. The subscription flow and the
/// management of existing subscriptions live in their own screens, so this
/// page never becomes a wall of switches.
class CalendarPage extends StatefulWidget {
  const CalendarPage({
    super.key,
    required this.scheduleController,
    this.service,
    this.autoSyncError,
  });

  final ScheduleController scheduleController;

  /// Injected in tests; the page creates a default service otherwise.
  final CalendarService? service;

  /// Last error of the automatic schedule synchronisation in the shell.
  /// It is shown here, so a silent failure is never silent.
  final String? autoSyncError;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> with WidgetsBindingObserver {
  late final CalendarService _service =
      widget.service ??
      CalendarService(
        store: SqfliteAppStore(),
        gateway: CalendarGateway(),
      );

  List<Subscription> _subscriptions = const [];
  bool _loading = true;
  String? _status;
  bool _statusIsError = false;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have granted a permission in the system settings, so the
    // state is re-read whenever the app comes back to the foreground.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      await _service.store.open();
      final subscriptions = await _service.store.subscriptions();
      if (!mounted) return;
      setState(() {
        _subscriptions = subscriptions;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _status = error.toString();
        _statusIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.scheduleController.data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('赛事日历'),
        actions: [
          IconButton(
            key: const Key('calendar-open-permission-settings'),
            tooltip: '权限管理',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PermissionSettingsPage(service: _service),
              ),
            ),
            icon: const Icon(Icons.settings_rounded),
          ),
          IconButton(
            key: const Key('calendar-refresh'),
            tooltip: '刷新状态',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            key: const Key('calendar-check-schedule'),
            tooltip: '检查赛程变更',
            onPressed: _syncing ? null : _checkScheduleChanges,
            icon: const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ContentSurface(
                child: AppScrollView(
                  padding: ApexInsets.page,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildStatus(),
                      if (widget.autoSyncError != null) ...[
                        const SizedBox(height: 12),
                        DataStateBanner(
                          title: '自动同步未完成',
                          message: widget.autoSyncError!,
                          icon: Icons.cloud_off_rounded,
                          tone: DataStateTone.danger,
                        ),
                      ],
                      const SizedBox(height: 16),
                      SectionHeader(
                        '订阅',
                        action: TextButton(
                          key: const Key('calendar-open-manage'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  SubscriptionManagePage(service: _service),
                            ),
                          ),
                          child: const Text('管理订阅'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        key: const Key('calendar-subscribe-open'),
                        onPressed: data == null ? null : () => _openFlow(data),
                        icon: const Icon(Icons.event_available_rounded),
                        label: const Text('订阅日历'),
                      ),
                      if (_status != null) ...[
                        const SizedBox(height: 12),
                        DataStateBanner(
                          title: _statusIsError ? '操作未完成' : '操作结果',
                          message: _status!,
                          icon: _statusIsError
                              ? Icons.cloud_off_rounded
                              : Icons.check_circle_outline_rounded,
                          tone: _statusIsError
                              ? DataStateTone.danger
                              : DataStateTone.success,
                        ),
                      ],
                      const SizedBox(height: 18),
                      const SectionHeader('赛程入口'),
                      const SizedBox(height: 8),
                      _buildScheduleEntry(context, data),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStatus() {
    if (_subscriptions.isEmpty) {
      return const DataStatePanel(
        title: '暂无订阅',
        message: '订阅后，赛事会出现在系统日历里，并在开赛前提醒你。',
        icon: Icons.notifications_none_rounded,
      );
    }
    final calendarCount = _subscriptions
        .where((item) => item.calendarEnabled)
        .length;
    final reminderCount = _subscriptions
        .where((item) => item.reminderEnabled)
        .length;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '当前有 ${_subscriptions.length} 个订阅',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '系统日历同步 $calendarCount 个，本地提醒 $reminderCount 个。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.notifications_active_rounded),
          ],
        ),
      ),
    );
  }

  /// The entry that leads to the schedule.
  ///
  /// The list of the races does not belong here any more. The schedule page
  /// shows the races with their own filter, and the subscription of a single
  /// weekend starts from the card of that weekend, so the calendar page only
  /// offers the way into the schedule.
  Widget _buildScheduleEntry(BuildContext context, SeasonData? data) {
    if (data == null) {
      return const DataStatePanel(
        key: Key('calendar-schedule-unloaded'),
        title: '赛程尚未加载',
        message: '请先在赛程页刷新赛程，再订阅赛事。',
        icon: Icons.calendar_month_outlined,
      );
    }
    final controller = widget.scheduleController;
    final next = controller.nextSeason;
    return Card(
      key: const Key('calendar-schedule-entry'),
      elevation: 0,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.calendar_month_outlined),
            title: const Text('查看完整赛程'),
            subtitle: Text(
              '${data.season} 赛季 · ${data.races.length} 场',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).pop(),
          ),
          if (next != null)
            ListTile(
              leading: const Icon(Icons.upcoming_outlined),
              title: Text('下一赛季 · ${next.season}'),
              subtitle: Text('${next.races.length} 站赛历已公布'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }

  /// Compares the current schedule with the subscribed sessions and moves
  /// the system calendar events and the local reminders onto it.
  Future<void> _checkScheduleChanges() async {
    final data = widget.scheduleController.data;
    if (data == null) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _status = '赛程尚未加载，请先在赛程页刷新。';
      });
      return;
    }
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final report = await _service.syncSchedule(data);
      await _refresh();
      if (!mounted) return;
      setState(() {
        _syncing = false;
        _statusIsError = false;
        _status = _describeSync(report);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _syncing = false;
        _statusIsError = true;
        _status = error.toString();
      });
    }
  }

  /// Describes the outcome of one synchronisation. The failed and the
  /// pending entries are part of the text, because a user who cannot see
  /// them cannot know that something needs a retry.
  static String _describeSync(ScheduleSyncReport report) {
    final parts = <String>[
      '赛程比对完成：新增 ${report.added.length}，变更 ${report.changed.length}',
    ];
    if (report.updatedEvents.isNotEmpty) {
      parts.add('更新系统日历事件 ${report.updatedEvents.length}');
    }
    if (report.rescheduledReminders.isNotEmpty) {
      parts.add('按新赛程重排提醒 ${report.rescheduledReminders.length}');
    }
    if (report.expiredReminders.isNotEmpty) {
      parts.add('${report.expiredReminders.length} 个新触发时间已过');
    }
    if (report.failedReminders.isNotEmpty) {
      parts.add('${report.failedReminders.length} 个提醒安排失败');
    }
    if (report.retried.isNotEmpty) {
      parts.add('${report.retried.length} 个赛事环节待重试');
    }
    if (report.conflicts.isNotEmpty) {
      parts.add('${report.conflicts.length} 个存在冲突待确认');
    }
    if (report.disappeared.isNotEmpty) {
      parts.add('${report.disappeared.length} 个赛事环节待核实');
    }
    return parts.join('；');
  }

  Future<void> _openFlow(SeasonData data) async {
    final controller = widget.scheduleController;
    final next = controller.nextSeason;
    final result = await CalendarSubscribeSheet.show(
      context,
      service: _service,
      data: data,
      nextSeason: next,
      // The season that comes next can always be read on demand, so the
      // flow can offer it even when its schedule is not in the store yet.
      onPrepareNextSeason: () async {
        if (controller.nextSeason == null) {
          final year = int.tryParse(controller.data?.season ?? '');
          if (year != null) await controller.loadNextSeason(year + 1);
        }
        await controller.loadAllNextSeasonSessions();
        return controller.nextSeason;
      },
      now: () => controller.now,
    );
    if (result == null || !mounted) return;
    try {
      final outcome = await _service.subscribe(
        scope: result.selection.scope,
        data: result.season,
        race: result.selection.race,
        session: result.selection.session,
        calendarId: result.calendarId,
        calendarEnabled: result.calendarEnabled,
        reminderEnabled: result.reminderEnabled,
        rule: result.rule,
        leadMinutes: result.leadMinutes,
      );
      await _refresh();
      if (!mounted) return;
      setState(() {
        _statusIsError = false;
        _status = outcome.message;
      });
      await showSubscribeResultDialog(
        context,
        outcome,
        onManage: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SubscriptionManagePage(service: _service),
          ),
        ),
      );
    } on SubscriptionScopeFinishedException catch (error) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _status = error.toString();
      });
      await showFinishedScopeDialog(context, error);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _status = error.toString();
      });
    }
  }

}
