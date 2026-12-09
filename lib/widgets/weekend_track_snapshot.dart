import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/formula1/formula1_weekend_repository.dart';
import '../data/race_header_images.dart';
import '../domain/race.dart';
import '../domain/weekend_schedule.dart';
import 'ui_primitives.dart';
import 'media_viewer.dart';
import 'network_media.dart';

class WeekendTrackSnapshot extends StatefulWidget {
  const WeekendTrackSnapshot({
    super.key,
    required this.race,
    this.repository,
    this.now,
  });

  final Race race;
  final WeekendScheduleRepository? repository;
  final DateTime Function()? now;

  @override
  State<WeekendTrackSnapshot> createState() => _WeekendTrackSnapshotState();
}

class _WeekendTrackSnapshotState extends State<WeekendTrackSnapshot> {
  late final WeekendScheduleRepository _repository =
      widget.repository ?? Formula1WeekendRepository();
  OfficialWeekendSchedule? _schedule;
  Object? _error;
  bool _loading = true;
  late DateTime _now;
  int _generation = 0;
  Timer? _stageTicker;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _now = _currentTime();
    _load();
    _stageTicker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = _currentTime());
    });
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) => _load());
  }

  DateTime _currentTime() => (widget.now ?? DateTime.now)().toUtc();

  Future<void> _load() async {
    final generation = ++_generation;
    if (_schedule == null) setState(() => _loading = true);
    try {
      final schedule = await _repository.fetchForCircuit(
        widget.race.circuitId,
        season: widget.race.season,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _schedule = schedule;
        _error = null;
        _loading = false;
        _now = _currentTime();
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
  void didUpdateWidget(covariant WeekendTrackSnapshot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.race.circuitId != widget.race.circuitId) _load();
  }

  @override
  void dispose() {
    _generation++;
    _stageTicker?.cancel();
    _refreshTimer?.cancel();
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completed = _schedule?.latestMediaSession(_now);
    final stagePhotos =
        _schedule?.photosForLatestCompletedStage(_now) ?? const <String>[];
    final fallback = raceHeaderImage(widget.race.circuitId);
    final images = stagePhotos.isNotEmpty
        ? stagePhotos
        : fallback == null
        ? const <String>[]
        : <String>[fallback];
    final sourceLabel = completed == null
        ? '最近可用赛事照片'
        : '${completed.name} · Formula 1 官方赛事照片';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('赛道快照'),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                sourceLabel,
                key: const Key('weekend-track-stage'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            if (_loading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '实时更新暂不可用，当前显示备用赛事照片。',
                  key: const Key('weekend-track-fallback'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              TextButton(
                key: const Key('weekend-track-retry'),
                onPressed: _load,
                child: const Text('重试'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          key: const Key('weekend-track-snapshot'),
          height: 190,
          child: images.isEmpty
              ? const Card(
                  child: Center(
                    child: Icon(Icons.photo_camera_back_rounded, size: 36),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => GestureDetector(
                    key: Key('weekend-track-image-$index'),
                    onTap: () =>
                        openMediaViewer(context, images, initialIndex: index),
                    child: SizedBox(
                      width: 300,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: NetworkMedia(
                          url: images[index],
                          fallbackUrl: fallback == images[index]
                              ? null
                              : fallback,
                          fallbackIcon: Icons.photo_camera_back_rounded,
                          maxCacheWidth: 960,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
