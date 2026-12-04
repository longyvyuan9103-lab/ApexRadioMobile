import 'dart:convert';
import 'dart:io';

import 'package:apex_radio/data/formula1/formula1_news_repository.dart';
import 'package:apex_radio/data/formula1/formula1_weekend_repository.dart';
import 'package:apex_radio/data/jolpica/jolpica_race_repository.dart';
import 'package:apex_radio/data/jolpica/jolpica_race_result_repository.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/session_result.dart';

Future<void> main() async {
  final races = JolpicaRaceRepository();
  final news = Formula1NewsRepository();
  final results = JolpicaRaceResultRepository();
  final weekends = Formula1WeekendRepository();
  final startedAt = DateTime.now().toUtc();
  try {
    final season = await races.fetchCurrentSeason();
    final feed = await news.fetchNewsPage(1);
    final completed = season.races
        .where((race) => race.status == RaceStatus.completed)
        .toList();
    final latestRace = completed.isEmpty
        ? season.races.firstOrNull
        : completed.last;
    final featuredRace = season.nextRace ?? season.races.firstOrNull;
    final weekend = featuredRace == null
        ? null
        : await weekends.fetchForCircuit(featuredRace.circuitId);
    SessionResult? raceResult;
    if (latestRace != null) {
      raceResult = await results.fetchResult(
        season: season.season,
        round: latestRace.round,
        type: SessionResultType.race,
        force: true,
      );
    }
    final payload = {
      'startedAtUtc': startedAt.toIso8601String(),
      'finishedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'schedule': {
        'source': season.sourceName,
        'season': season.season,
        'raceCount': season.races.length,
        'fetchedAt': season.fetchedAt.toUtc().toIso8601String(),
        'nextRace': season.nextRace?.name,
      },
      'news': {
        'source': 'Formula 1',
        'articleCount': feed.articles.length,
        'nextPage': feed.nextPage,
        'firstTitle': feed.articles.firstOrNull?.title,
      },
      'raceResult': {
        'round': raceResult?.round,
        'raceName': raceResult?.raceName,
        'entryCount': raceResult?.entries.length ?? 0,
        'winner': raceResult?.entries.firstOrNull?.driverName,
      },
      'weekendCountdown': {
        'source': weekend?.sourceUrl,
        'backgroundImageUrl': weekend?.backgroundImageUrl,
        'backgroundImageUrls': weekend?.backgroundImageUrls,
        'sessions': [
          for (final session in weekend?.sessions ?? const [])
            {
              'name': session.name,
              'startUtc': session.start.toUtc().toIso8601String(),
              'endUtc': session.end.toUtc().toIso8601String(),
            },
        ],
      },
      'networkOnly': true,
    };
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(payload));
    if (season.races.isEmpty ||
        feed.articles.isEmpty ||
        (raceResult?.entries.isEmpty ?? true) ||
        (weekend?.sessions.isEmpty ?? true)) {
      exitCode = 2;
    }
  } on Object catch (error, stackTrace) {
    stderr.writeln('LIVE_APP_DATA_CHECK_FAILED: $error');
    stderr.writeln(stackTrace);
    exitCode = 1;
  } finally {
    races.dispose();
    news.dispose();
    results.dispose();
    weekends.dispose();
  }
}
