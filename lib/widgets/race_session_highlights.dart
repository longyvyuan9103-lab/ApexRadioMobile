import 'package:material_ui/material_ui.dart';

import '../data/f1_media_catalog.dart';
import '../data/race_result_repository.dart';
import '../domain/race.dart';
import '../domain/session_result.dart';
import '../theme/apex_spacing.dart';
import 'network_media.dart';

class PolePositionCard extends StatefulWidget {
  const PolePositionCard({
    super.key,
    required this.race,
    required this.season,
    required this.repository,
  });

  final Race race;
  final String season;
  final RaceResultRepository repository;

  @override
  State<PolePositionCard> createState() => _PolePositionCardState();
}

class _PolePositionCardState extends State<PolePositionCard> {
  Future<SessionResult>? _future;

  @override
  void initState() {
    super.initState();
    final session = _session('排位赛');
    if (session?.start != null && !DateTime.now().isBefore(session!.start!)) {
      _future = widget.repository.fetchResult(
        season: widget.season,
        round: widget.race.round,
        type: SessionResultType.qualifying,
        sessionStart: session.start,
      );
    }
  }

  RaceSession? _session(String name) {
    for (final session in widget.race.sessions) {
      if (session.name == name) return session;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) {
      return const _HighlightShell(
        icon: Icons.timer_outlined,
        title: '本赛季杆位',
        child: Text('排位赛尚未开始，杆位待发布。'),
      );
    }
    return FutureBuilder<SessionResult>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _HighlightShell(
            icon: Icons.timer_outlined,
            title: '本赛季杆位',
            child: LinearProgressIndicator(),
          );
        }
        final result = snapshot.data;
        if (snapshot.hasError || result == null || result.entries.isEmpty) {
          return const _HighlightShell(
            icon: Icons.timer_outlined,
            title: '本赛季杆位',
            child: Text('杆位成绩尚未发布，可在排位赛成绩页重试。'),
          );
        }
        final pole = result.entries.first;
        final time = pole.q3.isNotEmpty
            ? pole.q3
            : pole.q2.isNotEmpty
            ? pole.q2
            : pole.q1;
        final driverId = pole.driverId.isNotEmpty
            ? pole.driverId
            : F1MediaCatalog.driverIdForName(pole.driverName) ?? '';
        return _HighlightShell(
          icon: Icons.timer_outlined,
          title: '本赛季杆位',
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 90,
                child: NetworkMedia(
                  url: F1MediaCatalog.driverImage(driverId),
                  fallbackIcon: Icons.person_rounded,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pole.driverName,
                      key: const Key('pole-driver'),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 3),
                    Text(pole.teamName),
                    const SizedBox(height: 6),
                    Text(
                      time.isEmpty ? '杆位时间待发布' : time,
                      key: const Key('pole-time'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SeasonFastestLapCard extends StatefulWidget {
  const SeasonFastestLapCard({
    super.key,
    required this.race,
    required this.season,
    required this.repository,
  });

  final Race race;
  final String season;
  final RaceResultRepository repository;

  @override
  State<SeasonFastestLapCard> createState() => _SeasonFastestLapCardState();
}

class _SeasonFastestLapCardState extends State<SeasonFastestLapCard> {
  Future<SessionResult>? _future;

  @override
  void initState() {
    super.initState();
    final start = widget.race.start;
    if (start != null && !DateTime.now().isBefore(start)) {
      _future = widget.repository.fetchResult(
        season: widget.season,
        round: widget.race.round,
        type: SessionResultType.race,
        sessionStart: start,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<SessionResult>(
      future: future,
      builder: (context, snapshot) {
        final entries = snapshot.data?.entries ?? const <SessionResultEntry>[];
        final candidates = entries.where(
          (entry) => entry.fastestLapLabel.isNotEmpty,
        );
        if (candidates.isEmpty) return const SizedBox.shrink();
        // Compare every published fastest-lap value instead of assuming the
        // race winner also set the session's fastest lap.
        final fastest = candidates.reduce((best, entry) {
          final bestSeconds = _seconds(best.fastestLapLabel);
          final currentSeconds = _seconds(entry.fastestLapLabel);
          if (bestSeconds == null) return best;
          if (currentSeconds != null && currentSeconds < bestSeconds) {
            return entry;
          }
          return best;
        });
        return Padding(
          padding: const EdgeInsets.only(top: ApexSpacing.gap12),
          child: _HighlightShell(
            icon: Icons.speed_rounded,
            title: '本赛季本站正赛最快圈',
            child: Text(
              '${fastest.driverName} · ${fastest.fastestLapLabel}'
              '${fastest.fastestLapNumber == null ? '' : ' · 第 ${fastest.fastestLapNumber} 圈'}',
            ),
          ),
        );
      },
    );
  }
}

double? _seconds(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final minutes = int.tryParse(parts.first);
  final seconds = double.tryParse(parts.last);
  return minutes == null || seconds == null ? null : minutes * 60 + seconds;
}

class _HighlightShell extends StatelessWidget {
  const _HighlightShell({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
