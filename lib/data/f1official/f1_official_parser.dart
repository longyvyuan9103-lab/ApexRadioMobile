/// Parser for the public Formula 1 race pages.
///
/// The official site publishes the calendar of a season as HTML and embeds a
/// schema.org description of every race weekend in the race page as JSON-LD.
/// The JSON-LD carries the start and the end of every session of the weekend
/// in UTC, which is what the calendar and the reminders need.
///
/// The parser is a pure function of the downloaded text, so it can be tested
/// without a network connection.
library;

import 'dart:convert';

/// One race weekend as the official calendar lists it.
class OfficialRaceStub {
  const OfficialRaceStub({
    required this.round,
    required this.slug,
    required this.name,
    required this.country,
    required this.track,
    required this.weekendText,
    this.weekendStart,
    this.weekendEnd,
  });

  /// The round number of the season.
  final int round;

  /// The path segment of the race page, for example `bahrain`.
  final String slug;

  /// The plain name of the Grand Prix, for example `Bahrain Grand Prix`.
  final String name;

  /// The country the race takes place in.
  final String country;

  /// The track or the city the race takes place at.
  final String track;

  /// The weekend date range as the official site writes it.
  final String weekendText;

  /// The first day of the weekend.
  ///
  /// The official site writes the days of a weekend but not the year, so the
  /// year of the season is used. The day is a calendar day, not an instant,
  /// and no hour is attached to it.
  final DateTime? weekendStart;

  /// The last day of the weekend.
  final DateTime? weekendEnd;
}

/// One session of a race weekend as the official site publishes it.
class OfficialSession {
  const OfficialSession({
    required this.key,
    required this.name,
    required this.start,
    required this.end,
  });

  /// The stable key of the session, for example `FirstPractice`.
  final String key;

  /// The display name of the session.
  final String name;

  /// The UTC instant the session starts.
  final DateTime start;

  /// The UTC instant the session ends.
  final DateTime? end;
}

/// The official calendar of one season.
class OfficialSeasonCalendar {
  const OfficialSeasonCalendar({required this.season, required this.races});

  /// The season the calendar belongs to.
  final int season;

  /// The race weekends in round order.
  final List<OfficialRaceStub> races;
}

/// Reads the calendar of [season] from the official calendar page.
///
/// Returns an empty calendar when the page lists no Grand Prix, which is the
/// case before the season is published.
OfficialSeasonCalendar parseOfficialCalendar(String html, int season) {
  final races = <OfficialRaceStub>[];
  for (final match in _raceTilePattern.allMatches(html)) {
    final stub = _stubOf(match.group(0)!, season);
    if (stub == null) continue;
    races.add(stub);
  }
  races.sort((a, b) => a.round.compareTo(b.round));
  return OfficialSeasonCalendar(season: season, races: races);
}

/// Reads the sessions of one race weekend from its race page.
///
/// Returns an empty list when the page carries no session description.
List<OfficialSession> parseOfficialSessions(String html) {
  final block = _jsonLdBlock(html);
  if (block == null) return const [];
  Object? decoded;
  try {
    decoded = jsonDecode(block);
  } on FormatException {
    return const [];
  }
  if (decoded is! Map<String, dynamic>) return const [];
  final events = decoded['subEvent'];
  if (events is! List) return const [];
  final sessions = <OfficialSession>[];
  for (final event in events) {
    if (event is! Map<String, dynamic>) continue;
    final name = event['name'];
    final startText = event['startDate'];
    if (name is! String || startText is! String) continue;
    final start = DateTime.tryParse(startText);
    if (start == null) continue;
    final endText = event['endDate'];
    final end = endText is String ? DateTime.tryParse(endText) : null;
    final label = _sessionLabel(name);
    if (label == null) continue;
    sessions.add(
      OfficialSession(
        key: label.key,
        name: label.name,
        start: start.toUtc(),
        end: end?.toUtc(),
      ),
    );
  }
  sessions.sort((a, b) => a.start.compareTo(b.start));
  return sessions;
}

final _raceTilePattern = RegExp(
  r'<a\s+[^>]*data-f1rd-a7s-click="event_tile_click"[^>]*>.*?</a>',
  dotAll: true,
);

/// Builds the stub of one race tile of the official calendar.
OfficialRaceStub? _stubOf(String tile, int season) {
  final slugMatch = RegExp(
    r'href="[^"]*/racing/\d+/([a-z0-9\-]+)"',
  ).firstMatch(tile);
  if (slugMatch == null) return null;
  final slug = slugMatch.group(1)!;
  if (slug == 'pre-season-testing') return null;

  final roundMatch = RegExp(r'>ROUND (\d+)<').firstMatch(tile);
  final round = int.tryParse(roundMatch?.group(1) ?? '');
  if (round == null) return null;

  final contextMatch = RegExp(
    r'data-f1rd-a7s-context="([A-Za-z0-9+/=]{20,})"',
  ).firstMatch(tile);
  var raceName = '';
  var sponsor = '';
  var country = '';
  var track = '';
  if (contextMatch != null) {
    final decoded = _decodeContext(contextMatch.group(1)!);
    if (decoded != null) {
      raceName = decoded['raceName']?.toString() ?? '';
      sponsor = decoded['sponsor_name']?.toString() ?? '';
      country = decoded['trackCountry']?.toString() ?? '';
      track = decoded['trackName']?.toString() ?? '';
    }
  }
  final name = _plainRaceName(raceName, sponsor);
  if (name.isEmpty) return null;

  // The class of the date differs between the seasons of the site, so the
  // pattern matches any of the technical type styles and only the text of
  // the date decides.
  final weekendMatch = RegExp(
    r'typography-module_technical-[a-z0-9-]+__[^>]*>([0-9]{1,2} - [0-9]{1,2} [A-Za-z]{3})<',
  ).firstMatch(tile);
  final weekendText = weekendMatch?.group(1) ?? '';
  final weekend = _weekendOf(weekendText, season);

  return OfficialRaceStub(
    round: round,
    slug: slug,
    name: name,
    country: country,
    track: track,
    weekendText: weekendText,
    weekendStart: weekend?.$1,
    weekendEnd: weekend?.$2,
  );
}

/// Reads the days of a weekend out of the text of the official site.
///
/// The text looks like `12 - 14 Mar`. The year is the year of the season, and
/// a weekend that crosses the turn of the year belongs to the next one.
(DateTime, DateTime)? _weekendOf(String text, int season) {
  final match = RegExp(
    r'^([0-9]{1,2})\s*-\s*([0-9]{1,2})\s+([A-Za-z]{3})$',
  ).firstMatch(text.trim());
  if (match == null) return null;
  final first = int.tryParse(match.group(1)!);
  final last = int.tryParse(match.group(2)!);
  final month = _months[match.group(3)!.toLowerCase()];
  if (first == null || last == null || month == null) return null;
  final start = DateTime.utc(season, month, first);
  // A weekend that crosses the turn of the year ends in the next one.
  final end = last < first
      ? DateTime.utc(season, month, last + 32)
      : DateTime.utc(season, month, last);
  return (start, end);
}

const _months = <String, int>{
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// Decodes the click context of a race tile.
Map<String, dynamic>? _decodeContext(String encoded) {
  var padded = encoded;
  while (padded.length % 4 != 0) {
    padded += '=';
  }
  try {
    final decoded = utf8.decode(base64Decode(padded));
    final value = jsonDecode(decoded);
    if (value is Map<String, dynamic>) return value;
  } on Object {
    return null;
  }
  return null;
}

/// Turns the sponsored title of the official site into a plain name.
///
/// The official title carries the sponsor and the season, for example
/// `FORMULA 1 GULF AIR BAHRAIN GRAND PRIX 2027`. The sponsor is removed by its
/// own name, because the official page states it separately, so the name of
/// the Grand Prix itself is never cut in half.
String _plainRaceName(String raw, String sponsor) {
  var value = raw.trim();
  if (value.isEmpty) return '';
  final trimmedSponsor = sponsor.trim();
  if (trimmedSponsor.isNotEmpty) {
    // The official title writes the sponsor in capitals while the click
    // context states it in title case, so the removal ignores the case.
    value = value.replaceAll(
      RegExp(RegExp.escape(trimmedSponsor), caseSensitive: false),
      ' ',
    );
  }
  value = value.replaceFirst('FORMULA 1', ' ').trim();
  value = value.replaceFirst(RegExp(r'\s+\d{4}$'), '').trim();
  final words = value
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return '';
  return words.map(_titleCase).join(' ');
}

/// Capitalises the first letter of a word and keeps the rest.
///
/// A word that is written in capitals only is lowered first, because the
/// official site writes some of the names in capitals and the application
/// looks the Chinese name up by the English name of the Grand Prix.
String _titleCase(String word) {
  if (word.isEmpty) return word;
  final lowered = word == word.toUpperCase() ? word.toLowerCase() : word;
  return lowered[0].toUpperCase() + lowered.substring(1);
}

/// Extracts the schema.org block of a race page.
String? _jsonLdBlock(String html) {
  final match = RegExp(
    r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>',
    dotAll: true,
  ).firstMatch(html);
  return match?.group(1)?.trim();
}

/// The key and the display name of a session of the official site.
({String key, String name})? _sessionLabel(String raw) {
  final value = raw.split(' - ').first.trim();
  return switch (value) {
    'Practice 1' => (key: 'FirstPractice', name: '第一次练习'),
    'Practice 2' => (key: 'SecondPractice', name: '第二次练习'),
    'Practice 3' => (key: 'ThirdPractice', name: '第三次练习'),
    'Qualifying' => (key: 'Qualifying', name: '排位赛'),
    'Sprint Qualifying' => (key: 'SprintQualifying', name: '冲刺排位'),
    'Sprint' => (key: 'Sprint', name: '冲刺赛'),
    'Race' => (key: 'Race', name: '正赛'),
    _ => null,
  };
}
