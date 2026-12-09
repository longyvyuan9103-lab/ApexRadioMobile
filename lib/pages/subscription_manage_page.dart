import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/calendar_service.dart';
import '../domain/calendar.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';
import '../theme/apex_spacing.dart';

/// Management of the existing subscriptions.
///
/// The page is separate from the subscription flow: creating a subscription
/// is a guided flow, while this page only changes and cancels what already
/// exists.
class SubscriptionManagePage extends StatefulWidget {
  const SubscriptionManagePage({super.key, required this.service});

  final CalendarService service;

  @override
  State<SubscriptionManagePage> createState() => _SubscriptionManagePageState();
}

class _SubscriptionManagePageState extends State<SubscriptionManagePage>
    with WidgetsBindingObserver {
  List<Subscription> _subscriptions = const [];
  Map<String, List<CalendarEventLink>> _links = {};
  List<SessionSnapshot> _pendingReview = const [];
  bool _loading = true;
  String? _status;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      await widget.service.store.open();
      final subscriptions = await widget.service.store.subscriptions();
      final links = <String, List<CalendarEventLink>>{};
      for (final subscription in subscriptions) {
        links[subscription.subscriptionId] = await widget.service
            .linksForSubscription(subscription.subscriptionId);
      }
      final pending = await widget.service.pendingReviewSessions();
      if (!mounted) return;
      setState(() {
        _subscriptions = subscriptions;
        _links = links;
        _pendingReview = pending;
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
    return Scaffold(
      appBar: AppBar(title: const Text('管理订阅')),
      body: SafeArea(
        child: ContentSurface(
          child: ListView(
            padding: ApexInsets.pageHeader,
            children: [
              if (_status != null) ...[
                DataStateBanner(
                  title: _statusIsError ? '操作未完成' : '操作结果',
                  message: _status!,
                  icon: _statusIsError
                      ? Icons.cloud_off_rounded
                      : Icons.check_circle_outline_rounded,
                  tone: _statusIsError ? DataStateTone.danger : DataStateTone.success,
                ),
                const SizedBox(height: 12),
              ],
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_subscriptions.isEmpty)
                const DataStatePanel(
                  title: '暂无订阅',
                  message: '在赛事日历页面点击「订阅日历」即可添加订阅。',
                  icon: Icons.event_busy_rounded,
                )
              else ...[
                const SectionHeader('当前订阅'),
                const SizedBox(height: 8),
                for (final subscription in _subscriptions)
                  _buildSubscription(subscription),
              ],
              if (_pendingReview.isNotEmpty) ...[
                const SizedBox(height: 18),
                const SectionHeader('待核实的赛事环节'),
                const SizedBox(height: 8),
                for (final snapshot in _pendingReview)
                  _buildPendingReview(snapshot),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubscription(Subscription subscription) {
    final scopeLabel = switch (subscription.scope) {
      SubscriptionScope.season => '整季',
      SubscriptionScope.race => '第 ${subscription.round} 轮',
      SubscriptionScope.session => '单个赛事环节',
    };
    final links = _links[subscription.subscriptionId] ?? const [];
    final conflicts = links
        .where((link) => link.syncStatus == CalendarSyncStatus.conflict)
        .toList(growable: false);
    final missing = links
        .where((link) => link.syncStatus == CalendarSyncStatus.missing)
        .toList(growable: false);
    final failed = links
        .where((link) => link.syncStatus == CalendarSyncStatus.failed)
        .toList(growable: false);
    return Card(
      key: Key('manage-subscription-${subscription.subscriptionId}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: ApexSpacing.gap10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(ApexSpacing.gap16, ApexSpacing.gap10, ApexSpacing.gap16, ApexSpacing.gap10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${subscription.season} 赛季 · $scopeLabel',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              _scopeDetail(subscription),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              key: Key(
                'manage-toggle-calendar-${subscription.subscriptionId}',
              ),
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: subscription.calendarEnabled,
              onChanged: (value) => _setCalendar(subscription, value),
              title: const Text('系统日历同步'),
              subtitle: const Text('关闭后移除本应用创建的事件。'),
            ),
            SwitchListTile(
              key: Key(
                'manage-toggle-reminder-${subscription.subscriptionId}',
              ),
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: subscription.reminderEnabled,
              onChanged: (value) => _setReminder(subscription, value),
              title: const Text('本地赛事提醒'),
              subtitle: Text(
                subscription.reminderEnabled
                    ? '当前为${subscription.reminderRule == ReminderRule.leadMinutes ? '提前 ${subscription.leadMinutes} 分钟' : '开赛时'}提醒。'
                    : '关闭后取消本地闹钟。',
              ),
            ),
            if (subscription.reminderEnabled)
              OutlinedButton.icon(
                key: Key(
                  'manage-reminder-time-${subscription.subscriptionId}',
                ),
                onPressed: () => _pickReminderTime(subscription),
                icon: const Icon(Icons.alarm_rounded),
                label: const Text('修改提醒时间'),
              ),
            if (conflicts.isNotEmpty) ...[
              const SizedBox(height: 6),
              DataStateBanner(
                title: '日历事件已被手动修改',
                message: '${conflicts.length} 个赛事环节与官方赛程不一致，'
                    '请选择处理方式，系统不会静默覆盖。',
                icon: Icons.warning_amber_rounded,
                tone: DataStateTone.warning,
                actionLabel: '处理冲突',
                actionKey: Key(
                  'manage-resolve-conflict-${subscription.subscriptionId}',
                ),
                onAction: () => _resolveConflict(conflicts.first),
              ),
            ],
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 6),
              DataStateBanner(
                title: '日历事件已被删除',
                message: '${missing.length} 个赛事环节的事件已不存在，下次同步会重建。',
                icon: Icons.event_busy_rounded,
                tone: DataStateTone.warning,
              ),
            ],
            if (failed.isNotEmpty) ...[
              const SizedBox(height: 6),
              DataStateBanner(
                title: '同步未完成',
                message: '${failed.length} 个赛事环节写入失败，下次同步会自动重试。',
                icon: Icons.cloud_off_rounded,
                tone: DataStateTone.danger,
              ),
            ],
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: Key('manage-cancel-${subscription.subscriptionId}'),
                onPressed: () => _cancel(subscription),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('取消订阅'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _scopeDetail(Subscription subscription) {
    switch (subscription.scope) {
      case SubscriptionScope.season:
        return '覆盖该赛季的全部赛事环节。';
      case SubscriptionScope.race:
        return '覆盖第 ${subscription.round} 轮的全部赛事环节。';
      case SubscriptionScope.session:
        return '只覆盖 ${subscription.internalEventId}。';
    }
  }

  Widget _buildPendingReview(SessionSnapshot snapshot) {
    return Card(
      key: Key('manage-review-${snapshot.internalEventId}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: ApexSpacing.gap8),
      child: ListTile(
        title: Text('${snapshot.raceName} · ${snapshot.sessionLabel}'),
        subtitle: Text(
          '源数据已无此赛事环节记录，请选择保留或确认移除。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              key: Key('manage-review-keep-${snapshot.internalEventId}'),
              onPressed: () => _keepDisappeared(snapshot.internalEventId),
              child: const Text('保留'),
            ),
            TextButton(
              key: Key('manage-review-cancel-${snapshot.internalEventId}'),
              onPressed: () => _confirmDisappeared(snapshot.internalEventId),
              child: const Text('确认移除'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setCalendar(Subscription subscription, bool value) async {
    try {
      await widget.service.setCalendarEnabled(
        subscription.subscriptionId,
        enabled: value,
      );
      await _load();
      _showStatus(value ? '已开启系统日历同步。' : '已关闭系统日历同步。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _setReminder(Subscription subscription, bool value) async {
    try {
      await widget.service.setReminderEnabled(
        subscription.subscriptionId,
        enabled: value,
      );
      await _load();
      _showStatus(value ? '已开启本地赛事提醒。' : '已关闭本地赛事提醒。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _pickReminderTime(Subscription subscription) async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap8, ApexSpacing.gap20, ApexSpacing.gap24),
        children: [
          for (final value in const [0, 5, 10, 15, 30]) ...[
            ListTile(
              key: Key('manage-reminder-option-$value'),
              title: Text(value == 0 ? '开赛时' : '提前 $value 分钟'),
              trailing: subscription.leadMinutes == value &&
                      subscription.reminderRule ==
                          (value == 0
                              ? ReminderRule.atStart
                              : ReminderRule.leadMinutes)
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop(value),
            ),
          ],
        ],
      ),
    );
    if (minutes == null) return;
    try {
      await widget.service.setReminderEnabled(
        subscription.subscriptionId,
        enabled: true,
        rule: minutes == 0 ? ReminderRule.atStart : ReminderRule.leadMinutes,
        leadMinutes: minutes == 0 ? subscription.leadMinutes : minutes,
      );
      await _load();
      _showStatus('提醒时间已更新。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _cancel(Subscription subscription) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('取消订阅'),
        content: const Text('将删除本应用创建的系统日历事件并取消本地提醒。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('manage-confirm-cancel'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('确认取消'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.service.cancelSubscription(subscription.subscriptionId);
      await _load();
      _showStatus('已取消订阅。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _resolveConflict(CalendarEventLink link) async {
    final resolution = await showDialog<ConflictResolution>(
      context: context,
      builder: (context) => SimpleDialog(
        key: const Key('manage-conflict-dialog'),
        title: const Text('处理日历冲突'),
        children: [
          for (final option in ConflictResolution.values)
            SimpleDialogOption(
              key: Key('manage-conflict-${option.name}'),
              onPressed: () => Navigator.of(context).pop(option),
              child: Text(option.label),
            ),
        ],
      ),
    );
    if (resolution == null) return;
    try {
      await widget.service.resolveConflict(link.internalEventId, resolution);
      await _load();
      _showStatus('冲突已按「${resolution.label}」处理。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _keepDisappeared(String internalEventId) async {
    try {
      await widget.service.keepDisappearedSession(internalEventId);
      await _load();
      _showStatus('已保留该赛事环节，系统日历事件未做改动。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  Future<void> _confirmDisappeared(String internalEventId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认移除'),
        content: const Text('将移除本应用为该赛事环节创建的系统日历事件并取消提醒。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('确认移除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.service.confirmDisappearedCancellation(internalEventId);
      await _load();
      _showStatus('已移除该赛事环节的系统日历事件与提醒。');
    } on Object catch (error) {
      _showStatus(error.toString(), error: true);
    }
  }

  void _showStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = error;
    });
  }
}
