import 'package:material_ui/material_ui.dart';

import 'data/media_picker.dart';
import 'data/network_status.dart';
import 'data/news_repository.dart';
import 'data/news_translator.dart';
import 'data/race_repository.dart';
import 'data/system_settings.dart';
import 'data/translation_settings.dart';
import 'pages/brand_splash_page.dart';
import 'pages/main_shell.dart';
import 'theme/apex_theme.dart';
import 'widgets/app_scroll_view.dart';
import 'widgets/apex_backdrop.dart';
import 'widgets/network_status_strip.dart';

/// The application with the red sign for a device without a network.
///
/// The sign sits above every page, so the reader knows that nothing can
/// be refreshed no matter which page is open. The room of the sign is
/// reserved above the navigator, so the pages do not add the room of the
/// status bar a second time.
class ApexRadioApp extends StatefulWidget {
  const ApexRadioApp({
    super.key,
    this.raceRepository,
    this.newsRepository,
    this.newsTranslator,
    this.mediaPicker,
    this.networkStatusService,
    this.translationSettings,
    this.autoLoadSchedule = true,
    this.showBrandSplash = true,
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
  final bool showBrandSplash;

  @override
  State<ApexRadioApp> createState() => _ApexRadioAppState();
}

class _ApexRadioAppState extends State<ApexRadioApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final NetworkStatusService _networkStatus =
      widget.networkStatusService ?? NetworkStatusService();
  late final TranslationSettingsController _translationSettings =
      widget.translationSettings ?? TranslationSettingsController();
  late final bool _ownsNetworkStatus =
      widget.networkStatusService == null;
  late final bool _ownsTranslationSettings =
      widget.translationSettings == null;

  @override
  void initState() {
    super.initState();
    if (_ownsNetworkStatus) _networkStatus.start();
    if (_ownsTranslationSettings) _translationSettings.load();
  }

  @override
  void dispose() {
    if (_ownsNetworkStatus) _networkStatus.dispose();
    if (_ownsTranslationSettings) _translationSettings.dispose();
    super.dispose();
  }

  /// Opens the network page of the system settings.
  ///
  /// The reader is told how to reach the page when the device refuses to
  /// open it, because a dead end without a way out is not a help.
  Future<void> _checkNetwork() async {
    final opened = await openNetworkSettings();
    if (opened) return;
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('无法打开系统网络设置，请手动进入「设置 → 网络和互联网」。'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final home = MainShell(
      raceRepository: widget.raceRepository,
      newsRepository: widget.newsRepository,
      newsTranslator: widget.newsTranslator,
      mediaPicker: widget.mediaPicker,
      networkStatusService: _networkStatus,
      translationSettings: _translationSettings,
      autoLoadSchedule: widget.autoLoadSchedule,
    );

    return MaterialApp(
      title: 'Apex Radio',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      scaffoldMessengerKey: _messengerKey,
      theme: buildApexTheme(),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        // The room of the sign is reserved above the navigator, so the
        // pages do not add the room of the status bar a second time.
        final content = MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(top: 0),
          ),
          child: child ?? const SizedBox.shrink(),
        );
        return ApexBackdrop(
          child: AnimatedBuilder(
            animation: _networkStatus,
            builder: (context, _) {
              // The room of the red sign is only reserved while the sign is
              // there. While the network is fine the sign is invisible, and
              // the room it would take is empty space above the header of
              // every page.
              final stripRoom = _networkStatus.isOffline
                  ? networkStatusStripHeight
                  : 0.0;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    children: [
                      SizedBox(height: media.padding.top + stripRoom),
                      Expanded(child: content),
                    ],
                  ),
                  Positioned(
                    top: media.padding.top,
                    left: 0,
                    right: 0,
                    child: NetworkStatusStrip(
                      service: _networkStatus,
                      onCheckNetwork: _checkNetwork,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
      home: widget.showBrandSplash
          ? BrandSplashPage(home: home)
          : home,
    );
  }
}