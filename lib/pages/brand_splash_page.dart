import 'dart:async';

import 'package:material_ui/material_ui.dart';

class BrandSplashPage extends StatefulWidget {
  const BrandSplashPage({super.key, required this.home});

  final Widget home;

  @override
  State<BrandSplashPage> createState() => _BrandSplashPageState();
}

class _BrandSplashPageState extends State<BrandSplashPage> {
  Timer? _timer;
  bool _showHome = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() => _showHome = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _showHome
          ? widget.home
          : const _BrandArtwork(key: Key('brand-splash')),
    );
  }
}

class _BrandArtwork extends StatelessWidget {
  const _BrandArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020D13),
      body: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth < 385
                  ? constraints.maxWidth * 0.78
                  : 300.0;
              return Semantics(
                image: true,
                label: 'Apex Radio',
                child: Image.asset(
                  'assets/branding/apex_splash.png',
                  width: width,
                  fit: BoxFit.contain,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
