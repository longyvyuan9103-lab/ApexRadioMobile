import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/formula1/formula1_weekend_repository.dart';
import '../data/race_header_images.dart';
import '../domain/race.dart';
import '../domain/weekend_schedule.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import 'countdown_clock.dart';
import 'network_media.dart';
import 'race_summary_card.dart';

class WeekendLiveSection extends StatefulWidget {
  const WeekendLiveSection({
    super.key,
    required this.race,
    required this.onTap,
    this.repository,
    this.featured = true,
    this.showCountdown = true,
    this.now,
    this.onSubscribe,
  });

  final Race race;
  final VoidCallback onTap;
  final WeekendScheduleRepository? repository;
  final bool featured;
  final bool showCountdown;
  final DateTime Function()? now;

  /// Subscribes this race weekend, when the page offers it.
  final VoidCallback? onSubscribe;

  @override
  State<WeekendLiveSection> createState() => _WeekendLiveSectionState();
}

class _WeekendLiveSectionState extends State<WeekendLiveSection> {
  late final WeekendScheduleRepository _repository =
      widget.repository ?? Formula1WeekendRepository();
  OfficialWeekendSchedule? _schedule;
  Object? _error;
  bool _loading = true;
  late DateTime _now;
  Timer? _ticker;
  Timer? _photoRefreshTimer;
  int _generation = 0;
  int _photoIndex = 0;
  int _photoTick = 0;
  String? _lastPhaseTitle;

  @override
  void initState() {
    super.initState();
    _now = _currentTime();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = _currentTime();
      final phaseTitle = _schedule?.snapshotAt(now).title;
      final phaseChanged =
          _lastPhaseTitle != null &&
          phaseTitle != null &&
          phaseTitle != _lastPhaseTitle;
      setState(() {
        _now = now;
        _photoTick++;
        final count = _schedule?.photosForLatestCompletedStage(now).length ?? 0;
        if (_photoTick % 4 == 0 && count > 1) {
          _photoIndex = (_photoIndex + 1) % count;
        }
      });
      if (phaseChanged) {
        _lastPhaseTitle = phaseTitle;
        unawaited(_load());
      }
    });
    _photoRefreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) _load();
    });
  }

  DateTime _currentTime() => (widget.now ?? DateTime.now)().toUtc();

  @override
  void didUpdateWidget(covariant WeekendLiveSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.race.circuitId != widget.race.circuitId) _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedule = await _repository.fetchForCircuit(
        widget.race.circuitId,
        season: widget.race.season,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _schedule = schedule;
        _loading = false;
        _now = _currentTime();
        _photoIndex = 0;
        _photoTick = 0;
        _lastPhaseTitle = schedule.snapshotAt(_now).title;
      });
    } on Object catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _ticker?.cancel();
    _photoRefreshTimer?.cancel();
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _schedule?.snapshotAt(_now);
    final networkPhotos =
        _schedule?.photosForLatestCompletedStage(_now) ?? const <String>[];
    final fallbackPhoto = raceHeaderImage(widget.race.circuitId);
    final countdownImages = networkPhotos.isNotEmpty
        ? networkPhotos
        : fallbackPhoto == null
        ? const <String>[]
        : [fallbackPhoto];
    final liveColor = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaceSummaryCard(
          key: widget.featured ? const Key('home-featured-race') : null,
          race: widget.race,
          featured: widget.featured,
          onTap: widget.onTap,
          statusLabelOverride: snapshot?.statusLabel,
          statusColorOverride: snapshot?.isLive == true ? liveColor : null,
          onSubscribe: widget.onSubscribe,
        ),
        if (widget.showCountdown) ...[
          const SizedBox(height: 8),
          _CountdownPanel(
            snapshot: snapshot,
            now: _now,
            loading: _loading,
            error: _error,
            onRetry: _load,
            imageUrls: countdownImages,
            fallbackImageUrl: fallbackPhoto,
            imageIndex: countdownImages.isEmpty
                ? 0
                : _photoIndex % countdownImages.length,
          ),
        ],
      ],
    );
  }
}

class _CountdownPanel extends StatelessWidget {
  const _CountdownPanel({
    required this.snapshot,
    required this.now,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.imageUrls,
    required this.fallbackImageUrl,
    required this.imageIndex,
  });

  final WeekendCountdownSnapshot? snapshot;
  final DateTime now;
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;
  final List<String> imageUrls;
  final String? fallbackImageUrl;
  final int imageIndex;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = snapshot;
    if (loading && current == null) {
      return _CountdownStateCard(
        key: const Key('weekend-countdown-loading'),
        imageUrl: imageUrls.firstOrNull ?? fallbackImageUrl,
        accent: scheme.primary,
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Expanded(child: Text('正在读取 Formula 1 官方阶段倒计时…', maxLines: 2)),
          ],
        ),
      );
    }
    if (error != null && current == null) {
      return _CountdownStateCard(
        key: const Key('weekend-countdown-error'),
        imageUrl: imageUrls.firstOrNull ?? fallbackImageUrl,
        accent: scheme.error,
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: scheme.error),
            const SizedBox(width: 8),
            const Expanded(child: Text('官方阶段倒计时暂不可用')),
            TextButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      );
    }
    if (current == null) return const SizedBox.shrink();
    final remaining = current.remainingAt(now);
    final accent = current.isLive ? scheme.primary : scheme.secondary;
    final parts = CountdownParts.from(remaining);
    final imageUrl = imageUrls.isEmpty ? null : imageUrls[imageIndex];
    return ClipRRect(
      key: const Key('weekend-countdown'),
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: accent.withAlpha(105)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 92),
          child: Stack(
            fit: StackFit.loose,
            children: [
              Positioned.fill(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 900),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final incoming = child.key == ValueKey(imageUrl);
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: Offset(incoming ? 1 : -1, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                    );
                  },
                  child: SizedBox.expand(
                    key: ValueKey(imageUrl),
                    child: NetworkMedia(
                      key: const Key('weekend-countdown-photo'),
                      url: imageUrl,
                      fallbackUrl: fallbackImageUrl == imageUrl
                          ? null
                          : fallbackImageUrl,
                      fallbackIcon: Icons.sports_motorsports_rounded,
                      fit: BoxFit.cover,
                      maxCacheWidth: 1600,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        ApexColors.background.withAlpha(220),
                        ApexColors.background.withAlpha(145),
                        ApexColors.background.withAlpha(202),
                      ],
                      stops: const [0, 0.48, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(ApexSpacing.gap14, ApexSpacing.gap8, ApexSpacing.gap14, ApexSpacing.gap6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          current.isLive
                              ? Icons.sensors_rounded
                              : Icons.timer_outlined,
                          color: accent,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            current.title,
                            key: const Key('weekend-countdown-title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Semantics(
                      key: const Key('weekend-countdown-value'),
                      label: remaining == null
                          ? '剩余时间未知'
                          : remaining == Duration.zero
                              ? '比赛已开始'
                              : '剩余 ${formatCountdownClock(remaining)}',
                      // There is no countdown left to show when the stage
                      // has started or when the source states no moment,
                      // so the digits are left out instead of showing a
                      // row of zeros.
                      child: remaining == null || remaining == Duration.zero
                          ? const SizedBox.shrink()
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: CountdownDigit(
                                    value: parts.days,
                                    label: '天',
                                    valueKey: const Key('weekend-countdown-days'),
                                    compact: true,
                                  ),
                                ),
                                CountdownDivider(color: accent, compact: true),
                                Expanded(
                                  child: CountdownDigit(
                                    value: parts.hours,
                                    label: '小时',
                                    valueKey: const Key('weekend-countdown-hours'),
                                    compact: true,
                                  ),
                                ),
                                CountdownDivider(color: accent, compact: true),
                                Expanded(
                                  child: CountdownDigit(
                                    value: parts.minutes,
                                    label: '分钟',
                                    valueKey: const Key('weekend-countdown-minutes'),
                                    compact: true,
                                  ),
                                ),
                                CountdownDivider(color: accent, compact: true),
                                Expanded(
                                  child: CountdownDigit(
                                    value: parts.seconds,
                                    label: '秒',
                                    valueKey: const Key('weekend-countdown-seconds'),
                                    compact: true,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 3),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'FORMULA 1 官方阶段时间',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withAlpha(145),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountdownStateCard extends StatelessWidget {
  const _CountdownStateCard({
    super.key,
    required this.imageUrl,
    required this.accent,
    required this.child,
  });

  final String? imageUrl;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: accent.withAlpha(105)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 120),
          child: Stack(
            fit: StackFit.loose,
            children: [
              Positioned.fill(
                child: NetworkMedia(
                  key: const Key('weekend-countdown-fallback-photo'),
                  url: imageUrl,
                  fallbackIcon: Icons.sports_motorsports_rounded,
                  fit: BoxFit.cover,
                  maxCacheWidth: 1600,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        ApexColors.background.withAlpha(226),
                        ApexColors.background.withAlpha(178),
                        ApexColors.background.withAlpha(218),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ApexSpacing.gap14,
                  vertical: ApexSpacing.gap12,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Center(child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

