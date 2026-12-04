import 'package:material_ui/material_ui.dart';

import 'data/media_picker.dart';
import 'data/news_repository.dart';
import 'data/news_translator.dart';
import 'data/race_repository.dart';
import 'pages/brand_splash_page.dart';
import 'pages/main_shell.dart';
import 'widgets/app_scroll_view.dart';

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
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE10600),
      brightness: Brightness.dark,
      surface: const Color(0xFF15161B),
    );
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
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF0C0D11),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0C0D11),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFF121318),
          indicatorColor: Color(0x40E10600),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: showBrandSplash ? BrandSplashPage(home: home) : home,
    );
  }
}
