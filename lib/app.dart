import 'package:material_ui/material_ui.dart';

import 'data/media_picker.dart';
import 'data/news_repository.dart';
import 'data/news_translator.dart';
import 'data/race_repository.dart';
import 'pages/brand_splash_page.dart';
import 'pages/main_shell.dart';
import 'theme/apex_theme.dart';
import 'widgets/app_scroll_view.dart';
import 'widgets/apex_backdrop.dart';

class ApexRadioApp extends StatelessWidget {
  const ApexRadioApp({
    super.key,
    this.raceRepository,
    this.newsRepository,
    this.newsTranslator,
    this.mediaPicker,
    this.autoLoadSchedule = true,
    this.showBrandSplash = true,
  });

  final RaceRepository? raceRepository;
  final NewsRepository? newsRepository;
  final NewsTranslator? newsTranslator;
  final MediaPicker? mediaPicker;
  final bool autoLoadSchedule;
  final bool showBrandSplash;

  @override
  Widget build(BuildContext context) {
    final home = MainShell(
      raceRepository: raceRepository,
      newsRepository: newsRepository,
      newsTranslator: newsTranslator,
      mediaPicker: mediaPicker,
      autoLoadSchedule: autoLoadSchedule,
    );

    return MaterialApp(
      title: 'Apex Radio',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: buildApexTheme(),
      builder: (context, child) =>
          ApexBackdrop(child: child ?? const SizedBox.shrink()),
      home: showBrandSplash ? BrandSplashPage(home: home) : home,
    );
  }
}
