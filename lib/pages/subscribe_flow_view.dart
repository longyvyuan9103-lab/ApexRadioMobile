import 'package:material_ui/material_ui.dart';

import '../data/calendar_service.dart';
import '../domain/calendar.dart';
import '../domain/race.dart';
import '../domain/race_progress.dart';
import '../widgets/data_states.dart';
import '../theme/apex_spacing.dart';

/// Scope the user picked in the subscription flow.
class SubscribeSelection {
  const SubscribeSelection({
    required this.scope,
    required this.race,
    this.session,
  });

  final SubscriptionScope scope;
  final Race race;
  final RaceSession? session;

  String get label => switch (scope) {
    SubscriptionScope.season => '整个赛季',
    SubscriptionScope.race => '第 ${race.round} 轮 · ${race.name}',
    SubscriptionScope.session =>
      '第 ${race.round} 轮 · ${race.name} · ${session?.name ?? ''}',
  };
}

/// Result of the subscription flow.
class SubscribeFlowResult {
  const SubscribeFlowResult({
    required this.selection,
    required this.season,
    required this.calendarEnabled,
    required this.reminderEnabled,
    required this.calendarId,
    required this.rule,
    required this.leadMinutes,
  });

  final SubscribeSelection selection;

  /// The season the subscription covers.
  ///
  /// The flow can move from a season that is over to the season that comes
  /// next, so the season the subscription belongs to is decided inside the
  /// flow and carried out with the result. The caller writes the
  /// subscription with this season, never with the one it started with.
  final SeasonData season;
  final bool calendarEnabled;
  final bool reminderEnabled;
  final int? calendarId;
  final ReminderRule rule;
  final int leadMinutes;
}

/// The body of the step by step subscription flow.
///
/// The flow asks for the permissions only when the user turns on the
/// feature that needs them, and it never shows a dialog of its own in place
/// of the system dialog.
///
/// The flow is the same in every place that offers it. The schedule page
/// opens it in a page of its own, the calendar page opens it in a sheet, and
/// both show the same steps and the same wording.
class SubscribeFlowView extends StatefulWidget {
  const SubscribeFlowView({
    super.key,
    required this.service,
    required this.data,
    this.initialSelection,
    this.onCompleted,
    this.onCancelled,
    this.asSheet = true,
    this.now,
    this.nextSeason,
    this.onPrepareNextSeason,
  });

  /// The calendar service the subscription is written to.
  final CalendarService service;

  /// The season the subscription covers.
  final SeasonData data;

  /// The scope the flow starts with.
  ///
  /// The schedule page offers a subscription of one weekend, so the flow
  /// starts with that weekend already selected.
  final SubscribeSelection? initialSelection;

  /// Called when the user confirms the subscription.
  final Future<void> Function(SubscribeFlowResult result)? onCompleted;

  /// Called when the user closes the flow without subscribing.
  final VoidCallback? onCancelled;

  /// True when the flow is shown as a sheet that can be dragged.
  ///
  /// A page of its own does not use a draggable sheet, because a sheet that
  /// can be dragged inside a page is a second gesture the user has to learn.
  final bool asSheet;

  /// The clock the flow judges the season with.
  ///
  /// The clock is injected so the warning about the races that already
  /// started is deterministic in a test.
  final DateTime Function()? now;

  /// The season after the one the flow starts with, when it is known.
  ///
  /// A season that has run every race of its calendar has nothing left to
  /// subscribe, so the flow offers the season that comes next instead.
  final SeasonData? nextSeason;

  /// Prepares the season that comes next and returns it.
  ///
  /// The sessions of a season are read one weekend at a time, so the
  /// caller loads them before the flow offers the whole season. The
  /// callback returns the season with its sessions, or null when the
  /// season cannot be read.
  final Future<SeasonData?> Function()? onPrepareNextSeason;

  @override
  State<SubscribeFlowView> createState() => _SubscribeFlowViewState();
}

enum SubscribeStep { features, scope, reminder, calendar, confirm }

/// The messages the permission checks report.
///
/// The messages are constants, so the flow can recognise one of its own
/// messages and drop it when the permission has been granted in the
/// meantime. A message that is left over would tell the user that a
/// permission is missing while the app can use it.
const _notificationDeniedMessage = '未获得通知权限，本地提醒无法弹出通知。';
const _notificationBlockedMessage = '通知权限已被永久拒绝，请在系统设置中为 Apex Radio 开启。';
const _calendarDeniedMessage = '未获得系统日历读写权限，日历同步不可用，其他功能不受影响。';
const _calendarBlockedMessage = '系统日历权限已被永久拒绝，请在系统设置中为 Apex Radio 开启。';

class _SubscribeFlowViewState extends State<SubscribeFlowView>
    with WidgetsBindingObserver {
  SubscribeStep _step = SubscribeStep.features;
  bool _calendarEnabled = false;
  bool _reminderEnabled = false;

  /// True when the user asked for the feature and the permission was the
  /// only thing that was missing.
  ///
  /// The permission can be granted in the system settings while the flow is
  /// open, so the switch is turned on as soon as the permission is there.
  bool _calendarRequested = false;
  bool _reminderRequested = false;
  bool _useLeadMinutes = false;
  int _leadMinutes = 10;
  SubscribeSelection? _selection;

  /// The season the flow subscribes.
  ///
  /// It is the season the flow started with, unless the user moves to the
  /// season that comes next because the current one is over.
  SeasonData? _targetSeason;

  /// The season the flow subscribes right now.
  SeasonData get _season => _targetSeason ?? widget.data;

  List<CalendarTarget> _calendars = const [];
  int? _calendarId;
  String? _status;
  bool _statusIsError = false;

  /// The progress of the season, used to warn about the races that have
  /// already started.
  SeasonProgress get _progress => SeasonProgress.of(
    _season,
    widget.now?.call() ?? DateTime.now(),
  );

  /// The ids of the subscriptions that are already active for the season.
  ///
  /// A scope that is already subscribed cannot be subscribed a second
  /// time. The user changes such a subscription in the management page.
  Set<String> _activeSubscriptionIds = const <String>{};

  /// True when the flow already asked about the season that comes next.
  ///
  /// The question is asked once, when the flow opens, so it is never asked
  /// again on a later step.
  bool _askedAboutNextSeason = false;

  /// True while the season that comes next is being read.
  ///
  /// The read can take a moment, because the sessions of a season come one
  /// weekend at a time. The page says so instead of looking frozen.
  bool _switchingSeason = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selection = widget.initialSelection;
    _loadCalendars();
    _loadActiveSubscriptions();
    // The question about the season comes first, so the user learns about
    // it before the flow asks for anything else.
    WidgetsBinding.instance.addPostFrameCallback((_) => _askAboutNextSeason());
  }

  /// Asks about the season that comes next before the flow begins.
  ///
  /// A season that has run every race of its calendar has nothing left to
  /// subscribe, so the flow asks about the season that comes next as soon
  /// as it opens. The user can still go back and leave the flow without
  /// subscribing anything.
  Future<void> _askAboutNextSeason() async {
    if (_askedAboutNextSeason) return;
    _askedAboutNextSeason = true;
    if (!_progress.isSeasonFinished) return;
    if (!_nextSeasonKnown) {
      // The season that comes next is not published, so there is nothing
      // to switch to. The flow says so and stays open: the user can still
      // read the page and leave it with the back button.
      _showStatus(
        '${_season.season} 赛季所有赛程均已完结，下一赛季赛程尚未公布。',
        error: true,
      );
      return;
    }
    final nextYear = widget.nextSeason?.season ?? _nextSeasonYear(_season.season);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('当前赛季所有赛程均已完结'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_season.season} 赛季的所有赛事环节都已结束，'
              '无法再订阅本季赛程。',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(
              '是否改为订阅 $nextYear 赛季的全部赛程？',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('subscribe-season-completed-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('暂不订阅'),
          ),
          FilledButton(
            key: const Key('subscribe-season-completed-next'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('订阅 $nextYear 赛季'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      // The user does not want to subscribe the next season either, so
      // the flow closes and the user is back where they came from.
      _leaveFlow();
      return;
    }
    final switched = await _switchToNextSeason();
    if (!mounted) return;
    if (!switched) {
      // The season that comes next could not be read. The flow does not
      // move on to the scope step of the season that is over: a scope of
      // that season can never be subscribed, so it would only lead the
      // user into a dead end. The page says what happened and the user
      // leaves it with the back button.
      return;
    }
    // The scope step follows right away, so the user can pick the whole
    // season of the new one or a single weekend of it.
    setState(() => _step = SubscribeStep.scope);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have granted the permission in the system settings, so
    // the state is read again when the app comes back to the foreground.
    if (state == AppLifecycleState.resumed) _refreshPermissionStatus();
  }

  /// Reads the active subscriptions of the season the flow subscribes.
  ///
  /// The season can change while the flow is open, so the subscriptions of
  /// the new season are read again after the change.
  Future<void> _reloadActiveSubscriptions() async {
    try {
      final ids = await widget.service.activeSubscriptionIds(
        season: _season.season,
      );
      if (!mounted) return;
      setState(() {
        _activeSubscriptionIds = ids;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = error.toString();
        _statusIsError = true;
      });
    }
  }

  Future<void> _loadActiveSubscriptions() async {
    try {
      final ids = await widget.service.activeSubscriptionIds(
        season: _season.season,
      );
      if (!mounted) return;
      setState(() {
        _activeSubscriptionIds = ids;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = error.toString();
        _statusIsError = true;
      });
    }
  }

  /// True when the scope is already subscribed.
  bool _isSubscribed(
    SubscriptionScope scope,
    Race race, [
    RaceSession? session,
  ]) {
    if (_activeSubscriptionIds.isEmpty) return false;
    final id = widget.service.subscriptionIdFor(
      scope: scope,
      season: _season.season,
      race: race,
      session: session,
    );
    return _activeSubscriptionIds.contains(id);
  }

  Future<void> _loadCalendars() async {
    try {
      final capabilities = await widget.service.gateway.capabilities();
      final calendars = capabilities.canWriteCalendar
          ? await widget.service.gateway.listCalendars()
          : const <CalendarTarget>[];
      if (!mounted) return;
      setState(() {
        _calendars = calendars.where((item) => item.canWrite).toList();
        _calendarId ??= _defaultCalendarId(_calendars);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = error.toString();
        _statusIsError = true;
      });
    }
  }

  int? _defaultCalendarId(List<CalendarTarget> calendars) {
    for (final calendar in calendars) {
      if (calendar.isPrimary) return calendar.id;
    }
    return calendars.isEmpty ? null : calendars.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final content = <Widget>[
      if (widget.asSheet) ...[
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
      Text(_title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(_subtitle, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 16),
      if (_status != null) ...[
        DataStateBanner(
          title: _statusIsError ? '操作未完成' : '提示',
          message: _status!,
          icon: _statusIsError
              ? Icons.cloud_off_rounded
              : Icons.info_outline_rounded,
          tone: _statusIsError ? DataStateTone.danger : DataStateTone.info,
        ),
        const SizedBox(height: 12),
      ],
      ..._buildStep(),
    ];
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap4, ApexSpacing.gap20, ApexSpacing.gap20),
      child: _buildActions(),
    );
    if (!widget.asSheet) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap12, ApexSpacing.gap20, ApexSpacing.gap8),
                children: content,
              ),
            ),
            actions,
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, controller) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap12, ApexSpacing.gap20, ApexSpacing.gap8),
                children: content,
              ),
            ),
            actions,
          ],
        ),
      ),
    );
  }

  String get _title => switch (_step) {
    SubscribeStep.features => '订阅赛事',
    SubscribeStep.scope => '选择订阅范围',
    SubscribeStep.reminder => '设置提醒时间',
    SubscribeStep.calendar => '选择目标日历',
    SubscribeStep.confirm => '确认订阅',
  };

  String get _subtitle => switch (_step) {
    SubscribeStep.features => '选择需要的功能，权限只在你开启时申请。',
    SubscribeStep.scope =>
      '${_season.season} 赛季 · 按整个赛季或某一站赛事订阅。',
    SubscribeStep.reminder => '本地提醒在赛事环节开始前触发。',
    SubscribeStep.calendar => '写入设备上的系统日历。',
    SubscribeStep.confirm => '确认后立即执行订阅。',
  };

  List<Widget> _buildStep() => switch (_step) {
    SubscribeStep.features => _buildFeatures(),
    SubscribeStep.scope => _buildScope(),
    SubscribeStep.reminder => _buildReminder(),
    SubscribeStep.calendar => _buildCalendar(),
    SubscribeStep.confirm => _buildConfirm(),
  };

  List<Widget> _buildFeatures() {
    return [
      _FeatureTile(
        key: const Key('subscribe-feature-calendar'),
        icon: Icons.event_available_rounded,
        title: '同步到手机系统日历',
        subtitle: '赛事会出现在你选择的系统日历里。',
        value: _calendarEnabled,
        onChanged: _toggleCalendar,
      ),
      const SizedBox(height: 10),
      _FeatureTile(
        key: const Key('subscribe-feature-reminder'),
        icon: Icons.notifications_active_rounded,
        title: 'Apex Radio 本地赛事提醒',
        subtitle: '离线也会提醒，提醒可能在系统限制下延迟。',
        value: _reminderEnabled,
        onChanged: _toggleReminder,
      ),
    ];
  }

  /// One scope option.
  ///
  /// A scope that is already subscribed is marked as such, and a tap on it
  /// says so instead of doing nothing. The management page is where an
  /// existing subscription is changed or cancelled.
  Widget _scopeTile({
    required Key key,
    required String title,
    required String subtitle,
    required bool selected,
    required bool subscribed,
    required VoidCallback onPick,
  }) {
    return _ChoiceTile(
      key: key,
      title: title,
      subtitle: subscribed
          ? '已订阅：如需修改或取消，请到「日历与提醒」页的订阅管理。'
          : subtitle,
      selected: selected,
      badge: subscribed ? '已订阅' : null,
      // The tile answers every tap. A scope that is already subscribed
      // says so when it is tapped, instead of doing nothing at all.
      onTap: onPick,
    );
  }

  /// The scope step.
  ///
  /// The step shows two choices instead of the whole calendar. The races of
  /// a season and every session of every weekend are far too long to scroll
  /// through, and the user only ever needs one of three things: the whole
  /// season, one weekend, or one session.
  List<Widget> _buildScope() {
    final races = _season.races;
    if (races.isEmpty) {
      return const [
        DataStatePanel(
          title: '暂无可订阅的赛程',
          message: '这个赛季还没有公布赛事，请稍后再来。',
          icon: Icons.event_busy_rounded,
        ),
      ];
    }
    final selection = _selection;
    final seasonSelected = selection?.scope == SubscriptionScope.season;
    final raceSelected = selection != null && !seasonSelected;
    return [
      _ScopeSummary(
        key: const Key('subscribe-scope-current'),
        season: _season.season,
        selection: selection,
        count: selection == null ? 0 : _sessionCount(selection),
      ),
      const SizedBox(height: 12),
      _scopeTile(
        key: const Key('subscribe-scope-season'),
        title: '整个赛季',
        subtitle: _progress.isSeasonFinished
            ? (_nextSeasonKnown
                ? '${_season.season} 赛季已全部完结，将改为订阅下一赛季。'
                : '${_season.season} 赛季已全部完结，本季已无可订阅的赛程。')
            : '${races.length} 场赛事的所有赛事环节。',
        subscribed: _isSubscribed(SubscriptionScope.season, races.first),
        selected: seasonSelected,
        onPick: _pickSeasonScope,
      ),
      const SizedBox(height: 10),
      _scopeTile(
        key: const Key('subscribe-scope-race-picker'),
        title: '选择某一站',
        subtitle: raceSelected ? '已选：${selection.label}' : '按分站或单个赛事环节订阅。',
        subscribed: raceSelected &&
            _isSubscribed(selection.scope, selection.race, selection.session),
        selected: raceSelected,
        onPick: _openRacePicker,
      ),
    ];
  }

  /// Picks the whole season and warns about the races that already started.
  ///
  /// A season that has run every race of its calendar has nothing left to
  /// subscribe, so the flow asks whether the season that comes next should
  /// be subscribed instead. A season that is only partly over keeps the
  /// existing behaviour: the user is warned and only the races that have
  /// not started are subscribed.
  Future<void> _pickSeasonScope() async {
    final races = _season.races;
    if (races.isEmpty) return;
    if (_isSubscribed(SubscriptionScope.season, races.first)) {
      // The season is subscribed already. The tile says so, and the answer
      // says where the subscription is changed.
      _showStatus(
        '${_season.season} 赛季已经订阅过了。如需修改或取消，'
        '请到「日历与提醒」页的订阅管理里操作。',
      );
      return;
    }
    final progress = _progress;
    if (progress.isSeasonFinished) {
      // The season is over, so there is nothing left in it to subscribe.
      // The way out is the season that comes next, so the flow offers it
      // instead of only reporting the state.
      await _offerNextSeason();
      return;
    }
    if (progress.hasStarted) {
      final confirmed = await _showSeasonFinishedDialog(progress);
      if (!confirmed) return;
    }
    setState(
      () => _selection = SubscribeSelection(
        scope: SubscriptionScope.season,
        race: races.first,
      ),
    );
  }

  /// Offers the season that comes next for a season that is over.
  ///
  /// A season that has run every race of its calendar has nothing left to
  /// subscribe, so the only way out is the season that comes next. When
  /// that season cannot be read, the page says so and names the next step
  /// the user can take.
  Future<void> _offerNextSeason() async {
    final nextYear = widget.nextSeason?.season ?? _nextSeasonYear(_season.season);
    if (!_canTryNextSeason) {
      _showStatus(
        '${_season.season} 赛季所有赛程均已完结，下一赛季赛程尚未公布，'
        '暂时没有可订阅的赛程。下一赛季公布后，这里会直接显示可订阅的范围。',
        error: true,
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('本季赛程已全部结束'),
        content: Text(
          '${_season.season} 赛季的所有赛事环节都已结束，无法再订阅本季赛程。'
          '是否改为订阅 $nextYear 赛季？',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            key: const Key('subscribe-season-switch-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('暂不订阅'),
          ),
          FilledButton(
            key: const Key('subscribe-season-switch-next'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('订阅 $nextYear 赛季'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _switchToNextSeason();
  }

  /// True when a season that comes next can be subscribed instead.
  ///
  /// A season that is over has nothing left to subscribe, so the flow only
  /// offers the next season when it is actually known.
  bool get _canTryNextSeason =>
      widget.nextSeason != null || widget.onPrepareNextSeason != null;

  /// True when the season that comes next is known.
  ///
  /// The question at the start of the flow is only asked for a season that
  /// is published, so the user is never asked to subscribe a season that
  /// does not exist yet. A season that can only be read on request is
  /// offered on the scope step, where the user asks for it.
  bool get _nextSeasonKnown => widget.nextSeason != null;

  /// Closes the flow without a subscription.
  ///
  /// The flow can be a page of its own or a sheet, so it is closed with the
  /// navigator of the flow itself.
  void _leaveFlow() {
    if (!mounted) return;
    final cancelled = widget.onCancelled;
    if (cancelled != null) {
      cancelled();
      return;
    }
    Navigator.of(context).pop();
  }

  /// The year of the season that comes next.
  String _nextSeasonYear(String season) {
    final year = int.tryParse(season);
    if (year == null) return '下一赛季';
    return '${year + 1}';
  }

  /// Moves the flow to the season that comes next.
  ///
  /// The sessions of a season are read one weekend at a time, so the
  /// caller loads them before the flow offers the whole season. The scope
  /// of the season is selected right away, because that is what the user
  /// asked for.
  Future<bool> _switchToNextSeason() async {
    if (!mounted) return false;
    if (_switchingSeason) return false;
    final nextYear = widget.nextSeason?.season ?? _nextSeasonYear(_season.season);
    setState(() {
      _switchingSeason = true;
      _status = '正在读取 $nextYear 赛季赛程…';
      _statusIsError = false;
    });
    var next = widget.nextSeason;
    final prepare = widget.onPrepareNextSeason;
    if (prepare != null) {
      try {
        final prepared = await prepare();
        if (prepared != null) next = prepared;
      } on Object catch (error) {
        if (!mounted) return false;
        setState(() {
          _switchingSeason = false;
          _status = '下一赛季赛程读取失败：$error';
          _statusIsError = true;
        });
        return false;
      }
    }
    final target = next;
    if (target == null || target.races.isEmpty) {
      if (!mounted) return false;
      setState(() {
        _switchingSeason = false;
        _status = '下一赛季赛程暂不可用，无法切换到下一赛季。'
            '${_season.season} 赛季所有赛程均已完结，暂时没有可订阅的赛程。';
        _statusIsError = true;
      });
      return false;
    }
    if (!mounted) return false;
    setState(() {
      _switchingSeason = false;
      _targetSeason = target;
      _selection = SubscribeSelection(
        scope: SubscriptionScope.season,
        race: target.races.first,
      );
      _status = '已切换到 ${target.season} 赛季，将按该赛季订阅。';
      _statusIsError = false;
    });
    await _reloadActiveSubscriptions();
    return true;
  }

  /// Warns that only the races that have not started can be subscribed.
  ///
  /// The wording names the races that are over, because the user asked for
  /// exactly this warning. The subscription itself is left to the service,
  /// which leaves the started sessions out.
  Future<bool> _showSeasonFinishedDialog(SeasonProgress progress) async {
    final completed = progress.completedRaces;
    final started = progress.startedRaces;
    final details = <String>[];
    if (completed.isNotEmpty) {
      details.add('已完成 ${completed.length} 站：${_namesOf(completed)}');
    }
    if (started.isNotEmpty) {
      details.add('已开赛 ${started.length} 站：${_namesOf(started)}');
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('部分赛事已经结束'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('有比赛已经完成，只能订阅剩下的全部比赛。'),
            const SizedBox(height: 12),
            for (final detail in details)
              Padding(
                padding: const EdgeInsets.only(bottom: ApexSpacing.gap4),
                child: Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ),
            const SizedBox(height: 8),
            Text(
              '订阅将只包含尚未开始的赛事环节。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('subscribe-season-warning-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('返回选择'),
          ),
          FilledButton(
            key: const Key('subscribe-season-warning-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('仅订阅剩余赛事'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// The names of the races, at most five of them.
  String _namesOf(List<RaceProgress> races) {
    final names = [for (final item in races) item.race.name];
    if (names.length <= 5) return names.join('、');
    return '${names.take(5).join('、')} 等 ${names.length} 站';
  }

  /// Opens the sheet that picks one weekend or one session.
  Future<void> _openRacePicker() async {
    final picked = await showModalBottomSheet<SubscribeSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _RacePickerSheet(
        data: _season,
        isSubscribed: _isSubscribed,
        now: widget.now?.call() ?? DateTime.now(),
        selected: _selection,
      ),
    );
    if (picked == null) return;
    setState(() => _selection = picked);
  }

  List<Widget> _buildReminder() {
    return [
      _ChoiceTile(
        key: const Key('subscribe-reminder-atstart'),
        title: '比赛开始时',
        subtitle: '在赛事环节开始的瞬间提醒。',
        selected: !_useLeadMinutes,
        onTap: () => setState(() => _useLeadMinutes = false),
      ),
      const SizedBox(height: 10),
      for (final minutes in const [5, 10, 15, 30])
        _ChoiceTile(
          key: Key('subscribe-reminder-lead-$minutes'),
          title: '提前 $minutes 分钟',
          subtitle: '在赛事环节开始前 $minutes 分钟提醒。',
          selected: _useLeadMinutes && _leadMinutes == minutes,
          onTap: () => setState(() {
            _useLeadMinutes = true;
            _leadMinutes = minutes;
          }),
        ),
      const SizedBox(height: 10),
      _ChoiceTile(
        key: const Key('subscribe-reminder-custom'),
        title: '自定义提前时间',
        subtitle: '当前为提前 $_leadMinutes 分钟。',
        selected: _useLeadMinutes && ![5, 10, 15, 30].contains(_leadMinutes),
        onTap: _pickCustomLead,
      ),
    ];
  }

  List<Widget> _buildCalendar() {
    if (_calendars.isEmpty) {
      return const [
        DataStatePanel(
          title: '暂无可写日历',
          message: '请先授予系统日历权限，或在系统中添加一个可写日历。',
          icon: Icons.event_busy_rounded,
        ),
      ];
    }
    final selection = _selection;
    final count = selection == null ? 0 : _sessionCount(selection);
    final reminder = _useLeadMinutes ? '提前 $_leadMinutes 分钟提醒' : '开赛时提醒';
    return [
      const _FlowNote(
        key: Key('subscribe-calendar-help'),
        icon: Icons.info_outline_rounded,
        text: '订阅后，下面选中的系统日历里会新增赛事日程：'
            '每个赛事环节一条，标题是「分站 · 赛事环节」，并带上你设置的提醒。',
      ),
      const SizedBox(height: 12),
      for (final calendar in _calendars) ...[
        _ChoiceTile(
          key: Key('subscribe-calendar-${calendar.id}'),
          title: calendar.displayName,
          subtitle: '所属账号：${calendar.accountName}\n'
              '将写入 $count 个赛事环节 · $reminder',
          badge: calendar.isPrimary ? '默认' : null,
          selected: _calendarId == calendar.id,
          onTap: () => setState(() => _calendarId = calendar.id),
        ),
        const SizedBox(height: 10),
      ],
      const _FlowNote(
        key: Key('subscribe-calendar-manage'),
        icon: Icons.tips_and_updates_outlined,
        text: '这里只决定新订阅写入哪个日历。要更换日历或取消订阅，'
            '请到「日历与提醒」页的订阅管理里操作。',
      ),
    ];
  }

  List<Widget> _buildConfirm() {
    final selection = _selection;
    if (selection == null) return const [];
    final count = _sessionCount(selection);
    final calendar = _calendars.where((item) => item.id == _calendarId);
    return [
      Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(ApexSpacing.gap16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ConfirmRow(label: '订阅范围', value: selection.label),
              _ConfirmRow(label: '赛季', value: _season.season),
              _ConfirmRow(
                label: '系统日历',
                value: _calendarEnabled
                    ? (calendar.isEmpty ? '未选择日历' : calendar.first.displayName)
                    : '不同步',
              ),
              _ConfirmRow(
                label: '本地提醒',
                value: _reminderEnabled
                    ? (_useLeadMinutes ? '提前 $_leadMinutes 分钟' : '开赛时')
                    : '不提醒',
              ),
              _ConfirmRow(label: '赛事阶段', value: '$count 个'),
            ],
          ),
        ),
      ),
    ];
  }

  int _sessionCount(SubscribeSelection selection) {
    switch (selection.scope) {
      case SubscriptionScope.season:
        return _season.races
            .fold<int>(0, (total, race) => total + race.sessions.length);
      case SubscriptionScope.race:
        return selection.race.sessions.length;
      case SubscriptionScope.session:
        return 1;
    }
  }

  Widget _buildActions() {
    if (_step == SubscribeStep.confirm) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('subscribe-confirm-back'),
              onPressed: () => setState(() => _step = SubscribeStep.scope),
              child: const Text('返回修改'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              key: const Key('subscribe-confirm-submit'),
              onPressed: _confirm,
              icon: const Icon(Icons.check_rounded),
              label: const Text('确认订阅'),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        if (_step != SubscribeStep.features)
          Expanded(
            child: OutlinedButton(
              key: const Key('subscribe-step-back'),
              onPressed: _back,
              child: const Text('上一步'),
            ),
          ),
        if (_step != SubscribeStep.features) const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            key: const Key('subscribe-step-next'),
            onPressed: _next,
            child: const Text('下一步'),
          ),
        ),
      ],
    );
  }

  void _back() {
    setState(() {
      _step = switch (_step) {
        SubscribeStep.features => SubscribeStep.features,
        SubscribeStep.scope => SubscribeStep.features,
        SubscribeStep.reminder => SubscribeStep.scope,
        SubscribeStep.calendar => SubscribeStep.reminder,
        SubscribeStep.confirm => SubscribeStep.scope,
      };
    });
  }

  Future<void> _next() async {
    switch (_step) {
      case SubscribeStep.features:
        if (!_calendarEnabled && !_reminderEnabled) {
          _showStatus('请至少选择一项功能。', error: true);
          return;
        }
        setState(() => _step = SubscribeStep.scope);
      case SubscribeStep.scope:
        if (_selection == null) {
          _showStatus('请选择订阅范围。', error: true);
          return;
        }
        if (!_calendarEnabled && !_reminderEnabled) {
          // The flow can start at the scope step when the season changed,
          // so the features are still asked for before anything is written.
          setState(() => _step = SubscribeStep.features);
          _showStatus('请先选择需要的功能，再确认订阅范围。');
          return;
        }
        setState(() =>
            _step = _reminderEnabled ? SubscribeStep.reminder : SubscribeStep.calendar);
      case SubscribeStep.reminder:
        setState(() =>
            _step = _calendarEnabled ? SubscribeStep.calendar : SubscribeStep.confirm);
      case SubscribeStep.calendar:
        if (_calendarEnabled && _calendarId == null) {
          _showStatus('请选择一个可写的系统日历。', error: true);
          return;
        }
        setState(() => _step = SubscribeStep.confirm);
      case SubscribeStep.confirm:
        break;
    }
  }

  Future<void> _pickCustomLead() async {
    final controller = TextEditingController(text: '$_leadMinutes');
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('自定义提前时间'),
        content: TextField(
          key: const Key('subscribe-reminder-custom-field'),
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: '分钟'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('subscribe-reminder-custom-confirm'),
            onPressed: () => Navigator.of(context).pop(
              int.tryParse(controller.text.trim()),
            ),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (value == null || value < 1) return;
    setState(() {
      _useLeadMinutes = true;
      _leadMinutes = value;
    });
  }

  Future<void> _toggleCalendar(bool value) async {
    if (!value) {
      setState(() => _calendarEnabled = false);
      return;
    }
    _calendarRequested = true;
    final granted = await _ensureCalendarPermission();
    if (!mounted) return;
    if (!granted) return;
    if (_calendarId == null) await _loadCalendars();
    if (!mounted) return;
    setState(() {
      _calendarEnabled = true;
      // The permission is available now, so an earlier message about it
      // would no longer describe the state of the app.
      if (_statusIsError &&
          (_status == _calendarDeniedMessage ||
              _status == _calendarBlockedMessage)) {
        _status = null;
        _statusIsError = false;
      }
    });
  }

  Future<void> _toggleReminder(bool value) async {
    if (!value) {
      setState(() => _reminderEnabled = false);
      return;
    }
    _reminderRequested = true;
    final granted = await _ensureNotificationPermission();
    if (!mounted) return;
    if (!granted) return;
    setState(() {
      _reminderEnabled = true;
      // The permission is available now, so an earlier message about it
      // would no longer describe the state of the app.
      if (_statusIsError &&
          (_status == _notificationDeniedMessage ||
              _status == _notificationBlockedMessage)) {
        _status = null;
        _statusIsError = false;
      }
    });
  }

  /// Asks for the calendar permission and reports whether it was granted.
  Future<bool> _ensureCalendarPermission() async {
    final capabilities = await widget.service.gateway.capabilities();
    if (capabilities.canWriteCalendar) return true;
    final result = await widget.service.gateway.requestCalendarPermission();
    if (!mounted) return false;
    if (result.granted) return true;
    _showStatus(
      result.needsSettings ? _calendarBlockedMessage : _calendarDeniedMessage,
      error: true,
    );
    return false;
  }

  /// Asks for the notification permission and reports whether it was granted.
  Future<bool> _ensureNotificationPermission() async {
    final capabilities = await widget.service.gateway.capabilities();
    if (capabilities.notificationsGranted) return true;
    final result = await widget.service.gateway.requestNotificationPermission();
    if (!mounted) return false;
    if (result.granted) return true;
    _showStatus(
      result.needsSettings ? _notificationBlockedMessage : _notificationDeniedMessage,
      error: true,
    );
    return false;
  }

  Future<void> _confirm() async {
    final selection = _selection;
    if (selection == null) return;
    final result = SubscribeFlowResult(
      selection: selection,
      season: _season,
      calendarEnabled: _calendarEnabled,
      reminderEnabled: _reminderEnabled,
      calendarId: _calendarEnabled ? _calendarId : null,
      rule: _useLeadMinutes ? ReminderRule.leadMinutes : ReminderRule.atStart,
      leadMinutes: _leadMinutes,
    );
    final onCompleted = widget.onCompleted;
    if (onCompleted != null) {
      await onCompleted(result);
      return;
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  void _showStatus(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = error;
    });
  }

  /// Reads the permission state again and drops a stale failure message.
  ///
  /// The user can grant a permission in the system settings while the
  /// flow is open. The message that reported the missing permission then
  /// describes a state that no longer exists, so it is removed as soon as
  /// the permission is available.
  Future<void> _refreshPermissionStatus() async {
    try {
      final capabilities = await widget.service.gateway.capabilities();
      if (!mounted) return;
      final notificationsReady = capabilities.notificationsGranted;
      final calendarReady = capabilities.canWriteCalendar;
      final stale = switch (_status) {
        _notificationDeniedMessage || _notificationBlockedMessage =>
          notificationsReady,
        _calendarDeniedMessage || _calendarBlockedMessage => calendarReady,
        _ => false,
      };
      // The user asked for the feature before, and the permission is there
      // now, so the switch follows the permission.
      final reminderNow = notificationsReady && _reminderRequested;
      final calendarNow = calendarReady && _calendarRequested;
      if (!stale && !reminderNow && !calendarNow) return;
      setState(() {
        if (stale) {
          _status = null;
          _statusIsError = false;
        }
        if (reminderNow) _reminderEnabled = true;
        if (calendarNow) _calendarEnabled = true;
      });
      if (calendarNow && _calendars.isEmpty) {
        // The list of the calendars was empty while the permission was
        // missing, so it is read again now that the permission is there.
        await _loadCalendars();
      }
    } on Object {
      // A permission state that cannot be read leaves the message in place.
    }
  }
}

/// The sheet that picks one weekend of the season or one session of it.
///
/// The sheet shows the weekends of the season as a list that can be
/// scrolled. Picking a weekend opens its sessions, so the user never has
/// to scroll through the sessions of every weekend of the season.
class _RacePickerSheet extends StatefulWidget {
  const _RacePickerSheet({
    required this.data,
    required this.isSubscribed,
    required this.now,
    this.selected,
  });

  /// The season the sheet offers.
  final SeasonData data;

  /// Reports whether a scope is already subscribed.
  final bool Function(SubscriptionScope scope, Race race, [RaceSession? session])
      isSubscribed;

  /// The clock the sheet judges the sessions with.
  ///
  /// A session that has started cannot be reminded any more, so it is not
  /// offered. The sheet and the service apply the same rule, so the user
  /// never picks something that the service refuses a moment later.
  final DateTime now;

  /// The scope the user has picked so far.
  final SubscribeSelection? selected;

  @override
  State<_RacePickerSheet> createState() => _RacePickerSheetState();
}

class _RacePickerSheetState extends State<_RacePickerSheet> {
  Race? _race;

  /// The weekends of the season that still have something to subscribe.
  ///
  /// A weekend whose every session has started has nothing left, so it is
  /// not offered. It is counted instead, so the user learns that it was
  /// left out on purpose.
  List<Race> get _openRaces {
    final nowMillis = widget.now.toUtc().millisecondsSinceEpoch;
    return widget.data.races
        .where((item) => !RaceProgress.of(item, nowMillis).isCompleted)
        .toList(growable: false);
  }

  /// True when a session of a weekend has already started.
  bool _hasStarted(RaceSession session) {
    final start = session.utcStartMillis;
    if (start == null) return false;
    return start <= widget.now.toUtc().millisecondsSinceEpoch;
  }

  @override
  Widget build(BuildContext context) {
    final race = _race;
    final openRaces = _openRaces;
    final hidden = widget.data.races.length - openRaces.length;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      builder: (context, controller) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap16, ApexSpacing.gap20, ApexSpacing.gap8),
              children: [
                Row(
                  children: [
                    if (race != null)
                      IconButton(
                        key: const Key('subscribe-picker-back'),
                        onPressed: () => setState(() => _race = null),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    Expanded(
                      child: Text(
                        race == null
                            ? '选择分站'
                            : '第 ${race.round} 轮 · ${race.name}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (race == null && openRaces.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: ApexSpacing.gap12),
                    child: DataStatePanel(
                      title: '本季赛程均已结束',
                      message: '这个赛季的赛事环节都已开始或已结束，没有可以订阅的内容。'
                          '请返回选择「整个赛季」，改为订阅下一赛季。',
                      icon: Icons.event_busy_rounded,
                    ),
                  ),
                if (race == null)
                  for (final item in openRaces)
                    Padding(
                      padding: const EdgeInsets.only(bottom: ApexSpacing.gap8),
                      child: _PickerTile(
                        key: Key('subscribe-picker-race-${item.round}'),
                        title: '第 ${item.round} 轮 · ${item.name}',
                        subtitle: item.sessions.map((s) => s.name).join(' / '),
                        enabled: !widget.isSubscribed(
                          SubscriptionScope.race,
                          item,
                        ),
                        badge: widget.isSubscribed(
                          SubscriptionScope.race,
                          item,
                        )
                            ? '已订阅'
                            : null,
                        onTap: () => setState(() => _race = item),
                      ),
                    ),
                if (race == null && hidden > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: ApexSpacing.gap8),
                    child: _PickerNote(
                      key: const Key('subscribe-picker-hidden'),
                      text: '已结束 $hidden 站未显示：这些分站的赛事环节都已开始或已结束，'
                          '无法再订阅。',
                    ),
                  ),
                if (race != null) ...[
                  _PickerTile(
                    key: const Key('subscribe-picker-whole-race'),
                    title: '订阅本站全部赛事环节',
                    subtitle: '${race.sessions.where((s) => !_hasStarted(s)).length} 个赛事环节',
                    enabled: race.sessions.any((s) => !_hasStarted(s)) &&
                        !widget.isSubscribed(
                          SubscriptionScope.race,
                          race,
                        ),
                    badge: widget.isSubscribed(
                      SubscriptionScope.race,
                      race,
                    )
                        ? '已订阅'
                        : null,
                    onTap: () => Navigator.of(context).pop(
                      SubscribeSelection(
                        scope: SubscriptionScope.race,
                        race: race,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final session in race.sessions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: ApexSpacing.gap8),
                      child: _PickerTile(
                        key: Key(
                          'subscribe-picker-session-${race.round}-${session.sessionKey}',
                        ),
                        title: session.name,
                        subtitle: session.hasExplicitTime
                            ? session.timeLabel
                            : '时间待定（源数据未给出具体时刻）',
                        enabled: !_hasStarted(session) &&
                            !widget.isSubscribed(
                              SubscriptionScope.session,
                              race,
                              session,
                            ),
                        badge: _hasStarted(session)
                            ? '已开始'
                            : (widget.isSubscribed(
                                  SubscriptionScope.session,
                                  race,
                                  session,
                                )
                                ? '已订阅'
                                : null),
                        onTap: () => Navigator.of(context).pop(
                          SubscribeSelection(
                            scope: SubscriptionScope.session,
                            race: race,
                            session: session,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A short note in the picker sheet.
class _PickerNote extends StatelessWidget {
  const _PickerNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The scope the flow subscribes right now.
///
/// The step tells the user what is picked, because the two cards below it
/// only show a name. Without this line the user cannot tell which of the
/// two is in force.
class _ScopeSummary extends StatelessWidget {
  const _ScopeSummary({
    super.key,
    required this.season,
    required this.selection,
    required this.count,
  });

  final String season;
  final SubscribeSelection? selection;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = selection;
    final text = current == null
        ? '尚未选择订阅范围：请点下面「整个赛季」或「选择某一站」其中一张卡片。'
        : '当前选择：${current.label}\n$season 赛季 · $count 个赛事环节';
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              current == null
                  ? Icons.radio_button_unchecked_rounded
                  : Icons.check_circle_rounded,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: current == null
                    ? theme.textTheme.bodyMedium
                    : theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short explanation that belongs to a step.
class _FlowNote extends StatelessWidget {
  const _FlowNote({
    super.key,
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// One row of the picker sheet.
class _PickerTile extends StatelessWidget {
  const _PickerTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.enabled,
    this.badge,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disabled = !enabled;
    return Card(
      elevation: 0,
      color: disabled
          ? theme.colorScheme.surfaceContainerHighest
          : theme.colorScheme.surface,
      child: ListTile(
        title: Row(
          children: [
            Flexible(child: Text(title)),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Text(
                badge!,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: disabled ? null : onTap,
      ),
    );
  }
}
class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final bool selected;

  /// Null when the option cannot be chosen, e.g. an already subscribed
  /// scope.
  final VoidCallback? onTap;

  /// A short note at the end of the title, e.g. 「已订阅」.
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap14, vertical: ApexSpacing.gap12),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withAlpha(28)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? scheme.primary
                : Theme.of(context).colorScheme.outline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          badge!,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.primary),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: scheme.primary),
            if (!selected && onTap == null)
              Icon(Icons.lock_outline_rounded, color: scheme.outline),
          ],
        ),
      ),
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  const _ConfirmRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
