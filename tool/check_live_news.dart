import 'dart:convert';
import 'dart:io';

import 'package:apex_radio/data/formula1/formula1_news_repository.dart';

Future<void> main() async {
  final repository = Formula1NewsRepository();
  final startedAt = DateTime.now().toUtc();
  try {
    final page = await repository.fetchNewsPage(1);
    final articles = page.articles.map((article) {
      return {
        'id': article.id,
        'title': article.title,
        'publishedAt': article.publishedAt?.toUtc().toIso8601String(),
        'url': article.url.toString(),
      };
    }).toList();
    final latestPublishedAt = page.articles
        .map((article) => article.publishedAt)
        .whereType<DateTime>()
        .fold<DateTime?>(
          null,
          (latest, value) =>
              latest == null || value.isAfter(latest) ? value : latest,
        );
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert({
        'startedAtUtc': startedAt.toIso8601String(),
        'finishedAtUtc': DateTime.now().toUtc().toIso8601String(),
        'articleCount': page.articles.length,
        'datedArticleCount': page.articles
            .where((article) => article.publishedAt != null)
            .length,
        'nextPage': page.nextPage,
        'latestPublishedAtUtc': latestPublishedAt?.toUtc().toIso8601String(),
        'articles': articles,
      }),
    );
    if (page.articles.isEmpty) exitCode = 2;
  } on Object catch (error, stackTrace) {
    stderr.writeln('LIVE_NEWS_CHECK_FAILED: $error');
    stderr.writeln(stackTrace);
    exitCode = 1;
  } finally {
    repository.dispose();
  }
}
