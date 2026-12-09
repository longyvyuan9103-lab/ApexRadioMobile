import 'package:material_ui/material_ui.dart';

import '../data/calendar_service.dart';
import '../domain/race.dart';
import '../theme/apex_spacing.dart';
import 'subscribe_flow_view.dart';

/// Shows what the subscription actually did.
///
/// The counts answer the question the user really asks: did the sessions
/// end up in the system calendar, and what did not work. A silent result
/// is not a result, so every entry point of the flow uses this dialog.
Future<void> showSubscribeResultDialog(
  BuildContext context,
  SubscriptionOutcome outcome, {
  VoidCallback? onManage,
}) async {
  if (!context.mounted) return;
  final lines = <String>[];
  final calendar = outcome.calendar;
  if (calendar != null) {
    final written = calendar.created.length + calendar.updated.length;
    lines.add(
      '系统日历：写入 $written 个赛事环节'
      '（新增 ${calendar.created.length}、更新 ${calendar.updated.length}）',
    );
    if (calendar.skipped.isNotEmpty) {
      lines.add('· ${calendar.skipped.length} 个缺少明确时间，未写入');
    }
    if (calendar.conflicts.isNotEmpty) {
      lines.add('· ${calendar.conflicts.length} 个被你在系统日历里改过，待确认');
    }
    if (calendar.failed.isNotEmpty) {
      lines.add(
        '· ${calendar.failed.length} 个写入失败：'
        '${outcome.failedCalendarTitles.join('、')}',
      );
    }
  }
  final reminders = outcome.reminders;
  if (reminders != null) {
    lines.add('本地提醒：安排 ${reminders.scheduled.length} 个');
    if (reminders.expired.isNotEmpty) {
      lines.add('· ${reminders.expired.length} 个触发时间已过，未安排');
    }
    if (reminders.failed.isNotEmpty) {
      lines.add(
        '· ${reminders.failed.length} 个提醒安排失败：'
        '${outcome.failedReminderTitles.join('、')}',
      );
    }
  }
  if (outcome.skippedPastTitles.isNotEmpty) {
    lines.add(
      '已跳过 ${outcome.skippedPastTitles.length} 个已开始或已结束的赛事环节',
    );
  }
  if (lines.isEmpty) {
    lines.add(outcome.message);
  }
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('订阅结果'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap2),
              child: Text(line),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('知道了'),
        ),
        if (onManage != null)
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onManage();
            },
            child: const Text('管理订阅'),
          ),
      ],
    ),
  );
}

/// Explains that the picked scope has nothing left to subscribe.
Future<void> showFinishedScopeDialog(
  BuildContext context,
  SubscriptionScopeFinishedException error,
) async {
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('无需订阅'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '「${error.scopeLabel}」的赛事环节都已开始或已结束，'
            '不再写入系统日历，也不再安排提醒。',
          ),
          const SizedBox(height: 12),
          const Text(
            '请重新订阅时选择一场尚未开始的分站，或改为订阅下一个赛季。',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('知道了'),
        ),
      ],
    ),
  );
}

/// Writes the subscription the flow confirmed and reports what it did.
///
/// Every entry point of the flow uses this function, so the subscription is
/// written in one way and reported in one way. The dialogs are shared, so
/// the wording of the result is the same in the calendar page and in the
/// schedule page.
Future<void> performSubscription({
  required BuildContext context,
  required CalendarService service,
  required SeasonData data,
  required SubscribeFlowResult result,
  VoidCallback? onManage,
}) async {
  try {
    final outcome = await service.subscribe(
      scope: result.selection.scope,
      data: data,
      race: result.selection.race,
      session: result.selection.session,
      calendarId: result.calendarId,
      calendarEnabled: result.calendarEnabled,
      reminderEnabled: result.reminderEnabled,
      rule: result.rule,
      leadMinutes: result.leadMinutes,
    );
    if (!context.mounted) return;
    await showSubscribeResultDialog(context, outcome, onManage: onManage);
  } on SubscriptionScopeFinishedException catch (error) {
    if (!context.mounted) return;
    await showFinishedScopeDialog(context, error);
  }
}