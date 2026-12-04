import 'package:material_ui/material_ui.dart';

import '../data/formula1/formula1_news_repository.dart';
import '../data/cached_race_result_repository.dart';
import '../data/jolpica/jolpica_race_repository.dart';
import '../data/composite_race_result_repository.dart';
import '../data/media_library_controller.dart';
import '../data/media_picker.dart';
import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/news_repository.dart';
import '../data/news_translator.dart';
import '../data/race_repository.dart';
import '../data/schedule_controller.dart';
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
    this.autoLoadSchedule = true,
  });

  final RaceRepository? raceRepository;
  final NewsRepository? newsRepository;
  final NewsTranslator? newsTranslator;
  final MediaPicker? mediaPicker;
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

  @override
  void initState() {
    super.initState();
    _scheduleController = ScheduleController(
      widget.raceRepository ?? JolpicaRaceRepository(),
    );
    _newsController = NewsController(
      widget.newsRepository ?? Formula1NewsRepository(),
    );
    _localizationController = NewsLocalizationController(
      _newsController,
      translator: widget.newsTranslator,
    );
    _mediaController = MediaLibraryController(
      widget.mediaPicker ?? const SystemMediaPicker(),
    );
    _resultRepository = CachedRaceResultRepository(
      CompositeRaceResultRepository(),
    );
    if (widget.autoLoadSchedule) {
      _scheduleController.load();
      _newsController.load();
    }
  }

  @override
  void dispose() {
    _localizationController.dispose();
    _scheduleController.dispose();
    _newsController.dispose();
    _mediaController.dispose();
    _resultRepository.dispose();
    super.dispose();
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
          ),
          SchedulePage(
            controller: _scheduleController,
            resultRepository: _resultRepository,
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
