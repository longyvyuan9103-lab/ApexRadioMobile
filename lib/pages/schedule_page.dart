import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/calendar_gateway.dart';
import '../data/calendar_service.dart';
import '../data/race_result_repository.dart';
import '../data/sqflite_app_store.dart';
import '../data/schedule_controller.dart';
import '../domain/calendar.dart';
import '../domain/race.dart';
import '../domain/race_progress.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';
import '../widgets/race_summary_card.dart';
import '../widgets/source_badge.dart';
import '../widgets/verification_tag.dart';
import '../widgets/weekend_live_section.dart';
import '../theme/apex_spacing.dart';
import 'archive_page.dart';
import 'calendar_page.dart';
import 'race_detail_page.dart';
import 'subscribe_dialogs.dart';
import 'subscribe_flow_view.dart';
import 'subscribe_schedule_page.dart';

/// The schedule of the season.
///
/// The page shows one season at a time. When the current season has run
/// every race of its calendar, a second page with the schedule of the next
/// season appears, and the page becomes two pages the user can swipe
/// between. Every page keeps its own filter and its own list, so the user
/// never loses the place they were at.
class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.controller,
    required this.resultRepository,
    this.calendarService,
    this.autoSyncError,
    this.isActive = true,
  });

  final ScheduleController controller;
  final RaceResultRepository resultRepository;

  /// Shared with the calendar page, so both use one store and one gateway.
  final CalendarService? calendarService;

  /// Last error of the automatic schedule synchronisation.
  final String? autoSyncError;

  /// True when the page is the one the user is looking at.
  ///
  /// The notice about the cross-check is a dialog, and a dialog may only
  /// appear over the page the user opened, so the page asks for it only
  /// while it is the visible one.
  final bool isActive;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage>
    with SingleTickerProviderStateMixin {
  /// The filter of the page of the season that is running.
  int _filter = 0;

  /// The filter of the page of the season that comes next.
  int _nextFilter = 0;

  /// The season the page shows, 0 for the next one and 1 for the current.
  ///
  /// The page opens on the season that comes next, because that is the
  /// season the user can act on. The season that is over is the second
  /// page, and the tab bar and the pager start on the same page.
  int _page = 0;

  final PageController _pageController = PageController(initialPage: 0);
  final ScrollController _scrollController = ScrollController();
  final ScrollController _nextScrollController = ScrollController();

  /// The bar that switches between the seasons folds away while the reader
  /// scrolls into the list of a season, and comes back when the list
  /// returns to its top.
  late final AnimationController _seasonTabsController =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
        value: 1,
      );

  /// True while the bar that switches between the seasons is on screen.
  bool _seasonTabsVisible = true;

  /// True while the sessions of the next season are being read.
  bool _loadingSessions = false;

  /// The ids of the subscriptions that are active for the season on screen.
  Set<String> _activeSubscriptionIds = const <String>{};

  /// True while the subscriptions of the season on screen are being read.
  bool _readingSubscriptions = false;

  /// The service the subscription is written to.
  ///
  /// The shell shares one service with the calendar page, so the store and
  /// the gateway of the app are opened once.
  CalendarService? _ownService;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncSeasonTabs);
    _nextScrollController.addListener(_syncSeasonTabs);
  }

  /// Folds the bar away when the list of the season on screen is scrolled
  /// down, and shows it again as soon as the list is back at its top.
  void _syncSeasonTabs() {
    if (!mounted) return;
    final active = _page == 0 ? _nextScrollController : _scrollController;
    final other = identical(active, _scrollController)
        ? _nextScrollController
        : _scrollController;
    final controller = active.hasClients
        ? active
        : (other.hasClients ? other : active);
    final offset = controller.hasClients ? controller.offset : 0.0;
    final shouldShow = offset <= 8;
    if (shouldShow == _seasonTabsVisible) return;
    setState(() => _seasonTabsVisible = shouldShow);
    if (shouldShow) {
      _seasonTabsController.forward();
    } else {
      _seasonTabsController.reverse();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_syncSeasonTabs);
    _nextScrollController.removeListener(_syncSeasonTabs);
    _seasonTabsController.dispose();
    _pageController.dispose();
    _scrollController.dispose();
    _nextScrollController.dispose();
    final own = _ownService;
    if (own != null) {
      // The service owns the store, so the store is closed with it.
      unawaited(_closeStore(own.store));
    }
    super.dispose();
  }

  /// Closes a store that may never have been opened.
  static Future<void> _closeStore(AppStore store) async {
    try {
      await store.close();
    } on Object {
      // The store was never opened, or the platform is already gone.
    }
  }

  CalendarService get _service =>
      widget.calendarService ??
      (_ownService ??= CalendarService(
        store: SqfliteAppStore(),
        gateway: CalendarGateway(),
      ));

  /// The season the page shows right now.
  ///
  /// The page opens on the season that comes next, so the state of the
  /// subscription follows the season the user is looking at.
  SeasonData? get _focusedSeason {
    final controller = widget.controller;
    if (!controller.showsNextSeason) return controller.data;
    return _page == 0 ? controller.nextSeason : controller.data;
  }

  /// True when the season on screen is subscribed.
  ///
  /// The icon of the subscription says so, so the user does not walk into
  /// the flow again for a season that is subscribed already.
  bool get _seasonSubscribed => _activeSubscriptionIds.isNotEmpty;

  /// Schedules a read of the subscriptions of the season on screen.
  ///
  /// The state is read whenever the page is built, so the icon follows a
  /// subscription that was made in another page as well. The page only
  /// rebuilds when the state changed, so the read cannot run in a circle.
  void _syncSubscriptionState(SeasonData? season) {
    if (season == null) return;
    if (_readingSubscriptions) return;
    _readingSubscriptions = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _readingSubscriptions = false;
        return;
      }
      _refreshSubscriptionState();
    });
  }

  /// Reads the subscriptions of the season on screen.
  ///
  /// The read happens again after a subscription, so the icon follows the
  /// subscription the user has just made.
  Future<void> _refreshSubscriptionState() async {
    final season = _focusedSeason;
    if (season == null) {
      _readingSubscriptions = false;
      return;
    }
    final key = season.season;
    try {
      final ids = await _service.activeSubscriptionIds(season: key);
      if (!mounted) {
        _readingSubscriptions = false;
        return;
      }
      final changed = _activeSubscriptionIds.length != ids.length ||
          !_activeSubscriptionIds.containsAll(ids);
      _activeSubscriptionIds = ids;
      if (changed) setState(() {});
    } on Object {
      // A state that cannot be read leaves the icon as it is.
    }
    _readingSubscriptions = false;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final data = widget.controller.data;
        _syncSubscriptionState(_focusedSeason);
        final subscribed = _seasonSubscribed;
        return Scaffold(
          appBar: AppBar(
            title: const Text('赛事日程'),
            actions: [
              SourceBadge(data == null ? '等待数据' : '在线数据'),
              IconButton(
                key: const Key('schedule-open-subscribe'),
                tooltip: subscribed
                    ? '本季赛程已订阅，如需修改请到「日历与提醒」页'
                    : '订阅赛程',
                onPressed: data == null || subscribed
                    ? null
                    : () => _openSubscribe(context),
                icon: Icon(
                  subscribed
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_active_outlined,
                  // The subscribed icon keeps the colour of the theme, so
                  // it reads as marked rather than as broken.
                  color: subscribed
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
              ),
              IconButton(
                key: const Key('schedule-open-calendar'),
                tooltip: '日历与提醒',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => CalendarPage(
                    scheduleController: widget.controller,
                    service: widget.calendarService,
                    autoSyncError: widget.autoSyncError,
                  )),
                ),
                icon: const Icon(Icons.event_available_rounded),
              ),
              IconButton(
                key: const Key('schedule-open-archive'),
                tooltip: '历年赛季',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ArchivePage()),
                ),
                icon: const Icon(Icons.history_rounded),
              ),
              IconButton(
                key: const Key('schedule-refresh'),
                tooltip: '刷新赛程',
                onPressed: widget.controller.isLoading
                    ? null
                    : widget.controller.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: ContentSurface(
              child: data == null
                  ? _buildInitialState()
                  : _buildSchedule(context, data),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInitialState() {
    if (widget.controller.status == ScheduleLoadStatus.error) {
      return DataErrorPanel(
        message: widget.controller.errorMessage ?? '请稍后重试。',
        onRetry: widget.controller.refresh,
      );
    }
    return const DataLoadingPanel(label: '正在获取赛季赛程与积分榜');
  }

  /// The body of the schedule.
  ///
  /// The body is one page when the season is still running, and two pages
  /// the user can swipe between when the season is over.
  Widget _buildSchedule(BuildContext context, SeasonData data) {
    final next = widget.controller.nextSeason;
    final dual = widget.controller.showsNextSeason;
    if (!dual) {
      return _buildSeason(
        context,
        data: data,
        isNext: false,
        filter: _filter,
        onFilter: (value) => setState(() => _filter = value),
        scrollController: _scrollController,
      );
    }
    final nextData = next;
    return Column(
      children: [
        SizeTransition(
          key: const Key('season-tab-bar'),
          sizeFactor: _seasonTabsController,
          alignment: Alignment.topLeft,
          child: _SeasonTabBar(
            labels: const ['下赛季', '本赛季（已完成）'],
            index: _page,
            onChanged: (index) {
              setState(() => _page = index);
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
              );
              _syncSeasonTabs();
            },
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _page = index);
              _syncSeasonTabs();
            },
            children: [
              _buildSeason(
                context,
                data: nextData,
                isNext: true,
                filter: _nextFilter,
                onFilter: (value) => setState(() => _nextFilter = value),
                scrollController: _nextScrollController,
              ),
              _buildSeason(
                context,
                data: data,
                isNext: false,
                filter: _filter,
                onFilter: (value) => setState(() => _filter = value),
                scrollController: _scrollController,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One page of the schedule.
  Widget _buildSeason(
    BuildContext context, {
    required SeasonData? data,
    required bool isNext,
    required int filter,
    required ValueChanged<int> onFilter,
    required ScrollController scrollController,
  }) {
    if (data == null) {
      return _buildNextSeasonState(context);
    }
    final tags = _verificationTags(data);
    final races = data.races.where((race) {
      return switch (filter) {
        1 => race.status != RaceStatus.completed,
        2 => race.status == RaceStatus.completed,
        _ => true,
      };
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.controller.isLoading || _loadingSessions)
          const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap8, ApexSpacing.gap20, ApexSpacing.gap16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${data.season} 赛季',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (isNext) ...[
                    const SizedBox(width: 8),
                    const StatusPill(
                      '赛历已公布',
                      color: Color(0xFF4CAF50),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${data.sourceName} · ${data.races.length} 场 · 赛道当地与北京时间',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '下拉或右上角联网刷新 · 最近获取 ${TimeOfDay.fromDateTime(data.fetchedAt.toLocal()).format(context)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (isNext && _loadingSessions) ...[
                const SizedBox(height: 10),
                Text(
                  '正在读取下一赛季各站赛事环节时刻…',
                  key: const Key('next-season-loading-sessions'),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              VerificationTags(children: tags),
              const SizedBox(height: 10),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('全部')),
                  ButtonSegment(value: 1, label: Text('待赛')),
                  ButtonSegment(value: 2, label: Text('已赛')),
                ],
                selected: {filter},
                onSelectionChanged: (selection) => onFilter(selection.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: AppRefreshIndicator(
            onRefresh: widget.controller.refresh,
            child: AppScrollbar(
              controller: scrollController,
              child: races.isEmpty
                  ? ListView(
                      controller: scrollController,
                      physics: appScrollPhysics,
                      padding: const EdgeInsets.all(ApexSpacing.gap32),
                      children: [
                        DataStatePanel(
                          key: const Key('schedule-empty'),
                          title: '当前筛选条件下没有比赛',
                          message: filter == 2
                              ? '本赛季尚未有已结束的比赛，或数据源暂未发布赛程。'
                              : '调整筛选条件查看其他比赛，不生成模拟赛程。',
                          icon: Icons.event_busy_rounded,
                          actionLabel: filter == 0 ? null : '查看全部',
                          onAction: filter == 0
                              ? null
                              : () => onFilter(0),
                        ),
                      ],
                    )
                  : ListView.separated(
                      key: Key(isNext ? 'race-list-next' : 'race-list'),
                      controller: scrollController,
                      physics: appScrollPhysics,
                      padding: const EdgeInsets.fromLTRB(ApexSpacing.gap20, ApexSpacing.gap0, ApexSpacing.gap20, ApexSpacing.gap24),
                      itemCount: races.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final race = races[index];
                        final key = Key(
                          isNext
                              ? 'next-race-${race.round}'
                              : 'schedule-race-${race.round}',
                        );
                        final onSubscribe = _canSubscribe(race)
                            ? () => _openSubscribe(context, race: race, isNext: isNext)
                            : null;
                        if (race.status == RaceStatus.next) {
                          return WeekendLiveSection(
                            key: key,
                            race: race,
                            featured: false,
                            showCountdown: false,
                            onTap: () => _showRaceDetails(context, race, isNext: isNext),
                            onSubscribe: onSubscribe,
                          );
                        }
                        return RaceSummaryCard(
                          key: key,
                          race: race,
                          onTap: () => _showRaceDetails(context, race, isNext: isNext),
                          onSubscribe: onSubscribe,
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  /// The state of the next season when it has no schedule yet.
  Widget _buildNextSeasonState(BuildContext context) {
    final controller = widget.controller;
    switch (controller.nextSeasonStatus) {
      case NextSeasonStatus.loading:
        return const DataLoadingPanel(label: '正在获取下一赛季赛程');
      case NextSeasonStatus.unpublished:
        return const DataStatePanel(
          key: Key('next-season-unpublished'),
          title: '下一赛季赛程尚未公布',
          message: '赛事方还没有发布下一赛季的赛历，公布后会自动出现在这里。',
          icon: Icons.event_busy_rounded,
        );
      case NextSeasonStatus.error:
        final season = int.tryParse(controller.data?.season ?? '');
        return DataErrorPanel(
          key: const Key('next-season-error'),
          message: controller.nextSeasonError ?? '下一赛季赛程读取失败。',
          onRetry: season == null
              ? controller.refresh
              : () => controller.loadNextSeason(season + 1),
        );
      case NextSeasonStatus.published:
      case NextSeasonStatus.idle:
        return const DataStatePanel(
          title: '下一赛季赛程暂不可用',
          message: '请下拉刷新后再试。',
          icon: Icons.cloud_off_rounded,
        );
    }
  }

  /// What the sources agreed on and what they did not.
  ///
  /// The schedule is read from more than one source, and the tags say what
  /// the sources agreed on and what they did not, so a difference is never
  /// hidden and a single source is never passed off as confirmed. A tag
  /// carries a few characters only; the full explanation stays in the
  /// tooltip, so the page keeps its room for the races.
  List<Widget> _verificationTags(SeasonData data) {
    final tags = <Widget>[];
    final sole = data.soleSource;
    if (sole != null) {
      tags.add(
        VerificationTag(
          key: const Key('schedule-crosscheck-sole'),
          label: '未交叉验证',
          tone: VerificationTone.unverified,
          detail:
              '目前只有「$sole」一个来源公布了这一季，'
              '第二个来源尚未发布，因此无法交叉核对。',
        ),
      );
    } else if (data.crossCheckSources.length >= 2) {
      tags.add(
        VerificationTag(
          key: const Key('schedule-crosscheck-ok'),
          label: '已交叉验证',
          tone: VerificationTone.verified,
          detail:
              '已由 ${data.crossCheckSources.join(' 与 ')} 交叉验证；'
              '存在差异的分站会在列表中标出。',
        ),
      );
    }
    if (data.disputedRounds.isNotEmpty) {
      final rounds = data.disputedRounds.toList()..sort();
      tags.add(
        VerificationTag(
          key: const Key('schedule-crosscheck-disputed'),
          label: '${rounds.length} 站有差异',
          tone: VerificationTone.warning,
          detail:
              '第 ${rounds.join('、')} 轮：按权威来源显示，差异已标明，未做隐藏。',
        ),
      );
    }
    if (data.withheldRounds.isNotEmpty) {
      final rounds = data.withheldRounds.toList()..sort();
      tags.add(
        VerificationTag(
          key: const Key('schedule-crosscheck-withheld'),
          label: '${rounds.length} 站未通过',
          tone: VerificationTone.info,
          detail:
              '第 ${rounds.join('、')} 轮只有单一来源报道，按规则暂不展示。',
        ),
      );
    }
    return tags;
  }

  /// True when the race can still be subscribed.
  ///
  /// A weekend whose every session has started has nothing left to remind
  /// about, so the action is not offered for it. The judgement uses the
  /// clock, like the rest of the app, so the entry and the list never
  /// disagree and the user never walks into a scope that cannot be
  /// subscribed.
  bool _canSubscribe(Race race) {
    if (race.status == RaceStatus.completed) return false;
    final progress = RaceProgress.of(
      race,
      widget.controller.now.toUtc().millisecondsSinceEpoch,
    );
    return !progress.isCompleted;
  }

  /// Opens the subscription flow.
  ///
  /// The flow of a weekend of the next season starts with that weekend
  /// already selected. The sessions of the next season are read first, so
  /// the flow can offer the real sessions of every weekend.
  Future<void> _openSubscribe(
    BuildContext context, {
    Race? race,
    bool isNext = false,
  }) async {
    final navigator = Navigator.of(context);
    final controller = widget.controller;
    var data = isNext ? controller.nextSeason : controller.data;
    if (race == null) {
      // The bell opens the flow for the season the page shows, so the
      // subscription belongs to the season the user is looking at.
      data = _focusedSeason ?? data;
    }
    if (data == null) return;
    if (isNext) {
      setState(() => _loadingSessions = true);
      await controller.loadAllNextSeasonSessions();
      if (!context.mounted) return;
      setState(() => _loadingSessions = false);
      data = controller.nextSeason;
      if (data == null) return;
    }
    final service = _service;
    final selection = race == null
        ? null
        : SubscribeSelection(scope: SubscriptionScope.race, race: race);
    // The season that comes after the one the flow starts with. It is
    // only offered when the flow starts with the season that is over, so
    // the user is never asked to switch to the season he is already in.
    final startsWithCurrent = data.season == controller.data?.season;
    final next = startsWithCurrent ? controller.nextSeason : null;
    final result = await navigator.push<SubscribeFlowResult>(
      MaterialPageRoute<SubscribeFlowResult>(
        builder: (_) => SubscribeSchedulePage(
          service: service,
          data: data!,
          initialSelection: selection,
          nextSeason: next,
          // The season that comes next can always be read on demand, so
          // the flow can offer it even when its schedule is not in the
          // store yet.
          onPrepareNextSeason: startsWithCurrent ? _prepareNextSeason : null,
          now: () => controller.now,
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await performSubscription(
      context: context,
      service: service,
      data: result.season,
      result: result,
    );
    if (!mounted) return;
    // The subscription has been written, so the icon of the subscription
    // has to follow it.
    await _refreshSubscriptionState();
  }

  /// Reads the sessions of every weekend of the season that comes next.
  ///
  /// The whole season is needed when the user subscribes to it, because
  /// every weekend of the season must carry its sessions.
  Future<SeasonData?> _prepareNextSeason() async {
    final controller = widget.controller;
    if (controller.nextSeason == null) {
      // The schedule of the season that comes next is not in the store
      // yet, so it is read now.
      final year = int.tryParse(controller.data?.season ?? '');
      if (year != null) await controller.loadNextSeason(year + 1);
    }
    await controller.loadAllNextSeasonSessions();
    return controller.nextSeason;
  }

  /// Opens the details of a race.
  ///
  /// The sessions of a weekend of the next season are read when the
  /// weekend is opened, because the official site publishes them on the
  /// page of that weekend.
  Future<void> _showRaceDetails(
    BuildContext context,
    Race race, {
    bool isNext = false,
  }) async {
    var target = race;
    final navigator = Navigator.of(context);
    if (isNext && race.sessions.isEmpty) {
      final sessions = await widget.controller.loadNextSeasonSessions(race.round);
      if (!context.mounted) return;
      if (sessions.isNotEmpty) target = race.copyWith(sessions: sessions);
    }
    if (!context.mounted) return;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => RaceDetailPage(
          race: target,
          season: target.season,
          resultRepository: widget.resultRepository,
        ),
      ),
    );
  }
}

/// The bar that switches between the two seasons.
///
/// The bar looks like the tab bar of the official site: the label of the
/// season that is shown is bold and carries a bar in the theme colour.
class _SeasonTabBar extends StatelessWidget {
  const _SeasonTabBar({
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The bar is a switch, not a headline: it stays thin so it does
    // not take the room the list needs.
    // The bar is a switch, not a headline: it stays thin and hugs
    // its labels, so it takes as little room as possible.
    return Container(
      color: scheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12),
              child: InkWell(
                key: Key('season-tab-$i'),
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap6),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: i == index
                            ? scheme.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    labels[i],
                    key: Key('season-tab-label-$i'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: i == index
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: i == index
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}