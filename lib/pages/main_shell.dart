import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/calendar_gateway.dart';
import '../data/calendar_service.dart';
import '../data/cached_race_result_repository.dart';
import '../data/composite_race_result_repository.dart';
import '../data/media_library_controller.dart';
import '../data/media_picker.dart';
import '../data/multi_source_news_repository.dart';
import '../data/multi_source_race_repository.dart';
import '../data/network_status.dart';
import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/news_repository.dart';
import '../data/news_translator.dart';
import '../data/online_first_translator.dart';
import '../data/race_repository.dart';
import '../data/schedule_controller.dart';
import '../data/translation_settings.dart';
import '../data/sqflite_app_store.dart';
import '../domain/calendar.dart';
import '../domain/race.dart';
import 'home_page.dart';
import 'media_page.dart';
import 'paddock_page.dart';
import 'schedule_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.raceRepository,
    this.newsRepository,
    this.newsTranslator,
    this.mediaPicker,
    this.networkStatusService,
    this.translationSettings,
    this.autoLoadSchedule = true,
  });

  final RaceRepository? raceRepository;
  final NewsRepository? newsRepository;
  final NewsTranslator? newsTranslator;
  final MediaPicker? mediaPicker;

  /// The service that says whether the device is online.
  final NetworkStatusService? networkStatusService;

  /// The settings of the translation.
  final TranslationSettingsController? translationSettings;
  final bool autoLoadSchedule;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  late final ScheduleController _scheduleController;
  late final NewsController _newsController;
  late final NewsLocalizationController _localizationController;
  late final MediaLibraryController _mediaController;
  late final CachedRaceResultRepository _resultRepository;
  late final NetworkStatusService _networkStatus;
  late final TranslationSettingsController _translationSettings;
  late final bool _ownsNetworkStatus;
  late final bool _ownsTranslationSettings;

  /// The calendar service that owns the one store and the one gateway of
  /// the app. It is created on demand, so a shell that never opens the
  /// calendar feature never opens the database.
  CalendarService? _calendarService;

  /// Fingerprint of the schedule that was synchronised last. A new instance
  /// of [SeasonData] is not a reliable signal on its own, because the
  /// controller notifies once before the load starts as well.
  String? _lastSyncedFingerprint;

  bool _scheduleSyncRunning = false;

  /// A newer schedule arrived while a synchronisation was running.
  bool _syncPending = false;

  /// Last error of the automatic synchronisation. The calendar page shows
  /// it, so a silent failure is never silent.
  String? _autoSyncError;

  CalendarService get _calendar => _calendarService ??= CalendarService(
        store: SqfliteAppStore(),
        gateway: CalendarGateway(),
      );

  @override
  void initState() {
    super.initState();
    // The application reads the schedule and the news from more than one
    // source, so neither of them depends on a single source. A repository
    // that the application injects replaces the whole chain, which is how
    // the tests run without a network.
    final injectedRace = widget.raceRepository;
    final multiSource = injectedRace == null ? MultiSourceRaceRepository() : null;
    _scheduleController = ScheduleController(
      injectedRace ?? multiSource!,
      multiSource: multiSource,
    );
    _newsController = NewsController(
      widget.newsRepository ?? MultiSourceNewsRepository(),
    );
    _networkStatus = widget.networkStatusService ?? NetworkStatusService();
    _ownsNetworkStatus = widget.networkStatusService == null;
    _translationSettings =
        widget.translationSettings ?? TranslationSettingsController();
    _ownsTranslationSettings = widget.translationSettings == null;
    if (_ownsNetworkStatus) _networkStatus.start();
    _localizationController = NewsLocalizationController(
      _newsController,
      translator: widget.newsTranslator ??
          OnlineFirstNewsTranslator(
            settings: _translationSettings,
            offline: F1NewsTranslator(),
            networkStatus: _networkStatus,
          ),
    );
    _mediaController = MediaLibraryController(
      widget.mediaPicker ?? const SystemMediaPicker(),
    );
    _resultRepository = CachedRaceResultRepository(
      CompositeRaceResultRepository(),
    );
    // The listener is registered before the first load, so a schedule
    // that is already available when the app starts is reconciled as well.
    _scheduleController.addListener(_onScheduleChanged);
    if (widget.autoLoadSchedule) {
      _scheduleController.load();
      _newsController.load();
    }
  }

  @override
  void dispose() {
    _scheduleController.removeListener(_onScheduleChanged);
    final calendar = _calendarService;
    if (calendar != null) {
      // The store belongs to this shell; the calendar page only borrows it.
      unawaited(_closeStore(calendar.store));
    }
    _localizationController.dispose();
    _scheduleController.dispose();
    _newsController.dispose();
    _mediaController.dispose();
    _resultRepository.dispose();
    if (_ownsNetworkStatus) _networkStatus.dispose();
    if (_ownsTranslationSettings) _translationSettings.dispose();
    super.dispose();
  }

  void _onScheduleChanged() {
    final data = _scheduleController.data;
    if (data == null) return;
    // The controller notifies once when the load starts and once when it
    // ends. Only the notification that carries a ready schedule counts.
    if (_scheduleController.status != ScheduleLoadStatus.ready) return;
    final fingerprint = scheduleSyncFingerprint(data);
    if (fingerprint == _lastSyncedFingerprint) return;
    unawaited(_runScheduleSync(data, fingerprint));
  }

  Future<void> _runScheduleSync(SeasonData data, String fingerprint) async {
    if (_scheduleSyncRunning) {
      // A synchronisation is already in flight. The newer schedule is
      // picked up when it finishes, so a change is never dropped.
      _syncPending = true;
      return;
    }
    _scheduleSyncRunning = true;
    try {
      final outcome = await syncScheduleForProduction(
        service: _calendar,
        data: data,
      );
      if (!mounted) return;
      if (outcome.error != null) {
        // The fingerprint stays unchanged on purpose: the next schedule
        // change retries the synchronisation instead of losing it.
        setState(() => _autoSyncError = outcome.error);
        return;
      }
      setState(() {
        _autoSyncError = null;
        _lastSyncedFingerprint = fingerprint;
      });
    } finally {
      _scheduleSyncRunning = false;
      if (mounted && _syncPending) {
        _syncPending = false;
        final current = _scheduleController.data;
        if (current != null &&
            _scheduleController.status == ScheduleLoadStatus.ready) {
          final next = scheduleSyncFingerprint(current);
          if (next != _lastSyncedFingerprint) {
            unawaited(_runScheduleSync(current, next));
          }
        }
      }
    }
  }

  void _selectTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomePage(
            controller: _scheduleController,
            newsController: _newsController,
            localizationController: _localizationController,
            resultRepository: _resultRepository,
            onOpenSchedule: () => _selectTab(1),
            networkStatusService: _networkStatus,
            translationSettings: _translationSettings,
          ),
          SchedulePage(
            controller: _scheduleController,
            resultRepository: _resultRepository,
            calendarService: _calendar,
            autoSyncError: _autoSyncError,
            isActive: _index == 1,
          ),
          PaddockPage(controller: _scheduleController),
          MediaPage(controller: _mediaController),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: '赛程',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events_rounded),
            label: '排名',
          ),
          NavigationDestination(
            icon: Icon(Icons.graphic_eq_outlined),
            selectedIcon: Icon(Icons.graphic_eq_rounded),
            label: 'TR 工作台',
          ),
        ],
      ),
    );
  }
}
/// Stable fingerprint of the schedule content that the production
/// synchronisation reacts to.
///
/// Two loads of the same schedule produce the same value; a changed start
/// or end time does not. The fields are the ones the system calendar event
/// is built from, so only a change that can reach the calendar can trigger
/// a synchronisation.
String scheduleSyncFingerprint(SeasonData data) {
  final parts = <String>[data.season];
  for (final race in data.races) {
    for (final session in race.sessions) {
      parts.add(
        sessionFingerprint(
          utcStartMillis: session.utcStartMillis,
          hasExplicitTime: session.hasExplicitTime,
          utcEndMillis: session.utcEndMillis,
          hasExplicitEnd: session.hasExplicitEnd,
          tzName: session.tzName ?? race.tzName ?? '',
          dateText: session.dateText,
          sessionLabel: session.name,
        ),
      );
    }
  }
  return contentHash(parts.join('|'));
}

/// Reconciles the system calendar and the local reminders with the
/// schedule.
///
/// Without a subscription there is nothing to reconcile, so the run is
/// skipped. A failure is returned as an error string instead of being
/// thrown: a failed synchronisation must never break the app.
Future<ScheduleSyncOutcome> syncScheduleForProduction({
  required CalendarService service,
  required SeasonData data,
}) async {
  try {
    await service.store.open();
    final subscriptions = await service.store.subscriptions();
    if (subscriptions.isEmpty) {
      return const ScheduleSyncOutcome.skipped();
    }
    final report = await service.syncSchedule(data);
    return ScheduleSyncOutcome.completed(report);
  } on Object catch (error) {
    return ScheduleSyncOutcome.failed(error.toString());
  }
}

/// Outcome of one production synchronisation.
class ScheduleSyncOutcome {
  const ScheduleSyncOutcome._({this.report, this.error, this.skipped = false});

  const ScheduleSyncOutcome.skipped() : this._(skipped: true);

  const ScheduleSyncOutcome.completed(ScheduleSyncReport report)
      : this._(report: report);

  const ScheduleSyncOutcome.failed(String error) : this._(error: error);

  /// The report of the synchronisation, `null` when the run was skipped.
  final ScheduleSyncReport? report;

  /// The error message, `null` when the run succeeded.
  final String? error;

  /// Whether the run was skipped because there was no subscription.
  final bool skipped;

  bool get ok => error == null;
}

/// Closes a store that may never have been opened.
Future<void> _closeStore(AppStore store) async {
  try {
    await store.close();
  } on Object {
    // The store was never opened, or the platform is already gone.
  }
}
