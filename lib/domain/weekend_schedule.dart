import '../core/time_format.dart';

class WeekendSessionWindow {
  const WeekendSessionWindow({
    required this.name,
    required this.start,
    required this.end,
  });

  final String name;
  final DateTime start;
  final DateTime end;

  bool contains(DateTime instant) =>
      !instant.isBefore(start) && instant.isBefore(end);
}

class OfficialWeekendSchedule {
  const OfficialWeekendSchedule({
    required this.sourceUrl,
    required this.sessions,
    this.backgroundImageUrls = const [],
  });

  final String sourceUrl;
  final List<WeekendSessionWindow> sessions;
  final List<String> backgroundImageUrls;

  String? get backgroundImageUrl => backgroundImageUrls.firstOrNull;

  WeekendSessionWindow? latestCompletedSession(DateTime instant) {
    final now = instant.toUtc();
    return sessions.where((session) => !session.end.isAfter(now)).lastOrNull;
  }

  WeekendSessionWindow? latestMediaSession(DateTime instant) {
    final now = instant.toUtc();
    final active = sessions
        .where((session) => session.contains(now))
        .firstOrNull;
    return active ?? latestCompletedSession(instant);
  }

  List<String> photosForLatestCompletedStage(DateTime instant) {
    if (backgroundImageUrls.isEmpty) return const [];
    final completed = latestMediaSession(instant);
    if (completed == null) return const [];
    final matching = backgroundImageUrls
        .where((url) => _photoMatchesStage(url, completed.name))
        .take(5)
        .toList(growable: false);
    if (matching.isNotEmpty) return matching;

    // The stage-specific gallery may not be present in the event page yet.
    // Other official photos from the same event remain a truthful fallback.
    return <String>{...backgroundImageUrls}.take(5).toList(growable: false);
  }

  static bool _photoMatchesStage(String url, String sessionName) {
    final source = Uri.decodeFull(url).toLowerCase();
    final isSprintQualifying =
        source.contains('sprint-qualifying') ||
        source.contains('sprint_qualifying') ||
        source.contains('sprintshootout') ||
        source.contains('sprint_shootout') ||
        source.contains('sprint shootout');
    if (sessionName == '冲刺排位') return isSprintQualifying;
    if (sessionName == '冲刺赛') {
      return source.contains('sprint') && !isSprintQualifying;
    }
    if (sessionName.contains('练习')) return source.contains('practice');
    if (sessionName.contains('排位')) {
      return source.contains('qualifying') && !isSprintQualifying;
    }
    if (sessionName == '正赛') {
      return source.contains('___race') ||
          source.contains('/race/') ||
          source.contains('_race_');
    }
    return false;
  }

  WeekendCountdownSnapshot snapshotAt(DateTime instant) {
    final now = instant.toUtc();
    final active = sessions
        .where((session) => session.contains(now))
        .firstOrNull;
    if (active != null) {
      return WeekendCountdownSnapshot(
        statusLabel: '进行中',
        title: '${active.name}进行中',
        detail: '距本阶段结束',
        target: active.end,
        isLive: true,
        isWeekendActive: true,
      );
    }
    final next = sessions
        .where((session) => session.start.isAfter(now))
        .firstOrNull;
    if (next != null) {
      final weekendStarted =
          sessions.isNotEmpty && !now.isBefore(sessions.first.start);
      return WeekendCountdownSnapshot(
        statusLabel: weekendStarted ? '进行中' : '下一站',
        title: '距${next.name}还有',
        detail: weekendStarted ? '下一阶段开始' : '周末首阶段开始',
        target: next.start,
        isLive: false,
        isWeekendActive: weekendStarted,
      );
    }
    return WeekendCountdownSnapshot(
      statusLabel: '已结束',
      title: '本站周末已结束',
      detail: '全部官方阶段已完成',
      target: null,
      isLive: false,
      isWeekendActive: false,
    );
  }
}

class WeekendCountdownSnapshot {
  const WeekendCountdownSnapshot({
    required this.statusLabel,
    required this.title,
    required this.detail,
    required this.target,
    required this.isLive,
    required this.isWeekendActive,
  });

  final String statusLabel;
  final String title;
  final String detail;
  final DateTime? target;
  final bool isLive;
  final bool isWeekendActive;

  Duration? remainingAt(DateTime instant) {
    final target = this.target;
    if (target == null) return null;
    final remaining = target.difference(instant.toUtc());
    return remaining.isNegative ? Duration.zero : remaining;
  }
}

String formatCountdownClock(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60);
  final seconds = safe.inSeconds.remainder(60);
  return '${formatTwoDigits(hours)}:'
      '${formatTwoDigits(minutes)}:'
      '${formatTwoDigits(seconds)}';
}

String countdownDayContext(Duration duration) {
  final days = duration.isNegative ? 0 : duration.inDays;
  return days == 0 ? '' : '$days 天';
}
