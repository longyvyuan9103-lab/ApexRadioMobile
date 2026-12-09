import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../api_client.dart';
import '../../domain/race.dart';
import '../circuit_coordinates.dart';
import '../circuit_timezones.dart';
import '../race_repository.dart';
import 'f1_official_parser.dart';
import 'official_circuit_map.dart';

/// Reads the schedule of a season from the public Formula 1 race pages.
///
/// The official site publishes the calendar of a season on one page and the
/// sessions of every race weekend on the page of that weekend. The page of
/// a weekend carries a schema.org description that states the start and the
/// end of every session in UTC.
///
/// The calendar is read once and kept in memory. The sessions of a weekend
/// are read when they are needed, because a season has more than twenty
/// weekends and every page is a separate request.
class F1OfficialRaceRepository implements RaceRepository {
  F1OfficialRaceRepository({HttpClient? client})
    : _client = createApiClient(client: client);

  /// The name of this source in the cross-check of the sources.
  static const sourceName = 'F1 官方';

  static final _baseUri = Uri.parse('https://www.formula1.com/en/racing/');
  final HttpClient _client;
  final Map<int, OfficialSeasonCalendar> _calendars = {};
  final Map<String, List<OfficialSession>> _sessions = {};

  /// The calendar of [season] as the official site publishes it.
  ///
  /// Returns an empty calendar when the season has no published Grand Prix.
  Future<OfficialSeasonCalendar> calendar(int season) async {
    final cached = _calendars[season];
    if (cached != null) return cached;
    final html = await _getText('$season.html');
    final parsed = parseOfficialCalendar(html, season);
    _calendars[season] = parsed;
    return parsed;
  }

  /// The sessions of one race weekend as the official site publishes them.
  Future<List<OfficialSession>> sessions(int season, String slug) async {
    final key = '$season/$slug';
    final cached = _sessions[key];
    if (cached != null) return cached;
    final html = await _getText('$season/$slug');
    final parsed = parseOfficialSessions(html);
    _sessions[key] = parsed;
    return parsed;
  }

  /// The race weekends of [season] with the days of every weekend.
  ///
  /// The calendar page states the days of a weekend but not the start of the
  /// sessions, so the races of this list carry the weekend and no time. The
  /// times are read when a weekend is opened or subscribed.
  Future<List<Race>> calendarRaces(int season) async {
    final calendar = await this.calendar(season);
    return [
      for (final stub in calendar.races) _raceOf(stub, const [], season),
    ];
  }

  /// The schedule of [season] with the sessions of every weekend.
  ///
  /// Every weekend of the season is read, so this costs one request per
  /// weekend. The caller decides when that is worth it.
  Future<SeasonData> fetchSeasonWithSessions(int season) async {
    final calendar = await this.calendar(season);
    final races = <Race>[];
    for (final stub in calendar.races) {
      final sessions = await this.sessions(season, stub.slug);
      races.add(_raceOf(stub, sessions, season));
    }
    return SeasonData(
      season: '$season',
      races: List.unmodifiable(races),
      standings: const [],
      fetchedAt: DateTime.now(),
      sourceName: sourceName,
    );
  }

  @override
  Future<SeasonData> fetchCurrentSeason() => fetchSeasonWithSessions(
    DateTime.now().toUtc().year,
  );

  /// Builds a race of the official schedule.
  Race _raceOf(
    OfficialRaceStub stub,
    List<OfficialSession> sessions,
    int season,
  ) {
    final raceStart = _startOfRace(sessions);
    final circuitId = officialCircuitId(stub.slug, track: stub.track);
    final zone = officialTimeZone(stub.slug) ?? circuitTimeZoneFor(circuitId);
    // The official race pages do not publish the position of a circuit, so
    // the coordinates of the circuit are added here. The values come from the
    // circuit table of the racing data service, which is the source the app
    // already uses for the coordinates of the seasons it knows.
    final coordinates = circuitCoordinatesFor(circuitId);
    return Race(
      round: stub.round,
      name: stub.name,
      circuit: stub.track.isEmpty ? stub.country : stub.track,
      circuitId: circuitId,
      season: '$season',
      location: stub.track.isEmpty ? stub.country : stub.track,
      country: stub.country,
      latitude: coordinates?.latitude,
      longitude: coordinates?.longitude,
      start: raceStart,
      hasExplicitTime: raceStart != null,
      status: RaceStatus.upcoming,
      weekendText: stub.weekendText.isEmpty ? null : stub.weekendText,
      weekendStart: stub.weekendStart,
      weekendEnd: stub.weekendEnd,
      sessions: List.unmodifiable([
        for (final session in sessions)
          RaceSession(
            sessionKey: session.key,
            name: session.name,
            start: session.start,
            end: session.end,
            hasExplicitTime: true,
            hasExplicitEnd: session.end != null,
            dateText: session.start.toIso8601String().substring(0, 10),
            tzName: zone,
          ),
      ]),
    );
  }

  /// The start of the race of a weekend.
  DateTime? _startOfRace(List<OfficialSession> sessions) {
    for (final session in sessions) {
      if (session.key == 'Race') return session.start;
    }
    return sessions.isEmpty ? null : sessions.first.start;
  }

  Future<String> _getText(String path) async {
    try {
      final uri = _baseUri.resolve(path);
      final request = await _client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw RaceDataException(
          '赛事服务返回错误（HTTP ${response.statusCode}）。',
        );
      }
      final bytes = await response
          .timeout(const Duration(seconds: 20))
          .fold<BytesBuilder>(
            BytesBuilder(copy: false),
            (builder, chunk) => builder..add(chunk),
          );
      if (bytes.length > 6 * 1024 * 1024) {
        throw const RaceDataException('赛事数据超过允许的大小。');
      }
      return utf8.decode(bytes.takeBytes());
    } on RaceDataException {
      rethrow;
    } on TimeoutException catch (error) {
      throw RaceDataException('赛事服务连接超时，请稍后重试。', error);
    } on SocketException catch (error) {
      throw RaceDataException('无法连接赛事服务，请检查网络。', error);
    } on FormatException catch (error) {
      throw RaceDataException('赛事服务返回了无效数据。', error);
    } on HttpException catch (error) {
      throw RaceDataException('赛事服务暂时不可用。', error);
    }
  }

  @override
  void dispose() {
    _client.close(force: true);
  }
}