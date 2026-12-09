class CircuitRaceLapRecord {
  const CircuitRaceLapRecord({
    required this.driver,
    required this.lapTime,
    required this.year,
  });

  final String driver;
  final String lapTime;
  final int year;
}

/// Formula 1 circuit pages label this field "Fastest lap time". It is the
/// official race lap record, not an all-time qualifying or practice record.
///
/// The values of the circuits the season of 2027 races on were read from the
/// race pages of that season on 2026-12-08, and the pages of the three
/// circuits the season adds were read from the pages of the last race held
/// on each of them.
CircuitRaceLapRecord? circuitRaceLapRecord(String circuitId) =>
    _raceLapRecords[circuitId];

const _raceLapRecords = <String, CircuitRaceLapRecord>{
  'albert_park': CircuitRaceLapRecord(
    driver: 'Charles Leclerc',
    lapTime: '1:19.813',
    year: 2024,
  ),
  'shanghai': CircuitRaceLapRecord(
    driver: 'Michael Schumacher',
    lapTime: '1:32.238',
    year: 2004,
  ),
  'suzuka': CircuitRaceLapRecord(
    driver: 'Kimi Antonelli',
    lapTime: '1:30.965',
    year: 2025,
  ),
  'miami': CircuitRaceLapRecord(
    driver: 'Max Verstappen',
    lapTime: '1:29.708',
    year: 2023,
  ),
  'villeneuve': CircuitRaceLapRecord(
    driver: 'Valtteri Bottas',
    lapTime: '1:13.078',
    year: 2019,
  ),
  'monaco': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:12.909',
    year: 2021,
  ),
  'catalunya': CircuitRaceLapRecord(
    driver: 'Oscar Piastri',
    lapTime: '1:15.743',
    year: 2025,
  ),
  'red_bull_ring': CircuitRaceLapRecord(
    driver: 'Oscar Piastri',
    lapTime: '1:07.924',
    year: 2025,
  ),
  'silverstone': CircuitRaceLapRecord(
    driver: 'Max Verstappen',
    lapTime: '1:27.097',
    year: 2020,
  ),
  'spa': CircuitRaceLapRecord(
    driver: 'Sergio Perez',
    lapTime: '1:44.701',
    year: 2024,
  ),
  'hungaroring': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:16.627',
    year: 2020,
  ),
  'zandvoort': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:11.097',
    year: 2021,
  ),
  'monza': CircuitRaceLapRecord(
    driver: 'Lando Norris',
    lapTime: '1:20.901',
    year: 2025,
  ),
  'madring': CircuitRaceLapRecord(
    driver: 'George Russell',
    lapTime: '1:35.587',
    year: 2026,
  ),
  'baku': CircuitRaceLapRecord(
    driver: 'Charles Leclerc',
    lapTime: '1:43.009',
    year: 2019,
  ),
  'sepang': CircuitRaceLapRecord(
    driver: 'Sebastian Vettel',
    lapTime: '1:34.080',
    year: 2017,
  ),
  'bahrain': CircuitRaceLapRecord(
    driver: 'Pedro de la Rosa',
    lapTime: '1:31.447',
    year: 2005,
  ),
  'jeddah': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:30.734',
    year: 2021,
  ),
  'portimao': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:18.750',
    year: 2020,
  ),
  'istanbul': CircuitRaceLapRecord(
    driver: 'Juan Pablo Montoya',
    lapTime: '1:24.770',
    year: 2005,
  ),
  'marina_bay': CircuitRaceLapRecord(
    driver: 'Lewis Hamilton',
    lapTime: '1:33.808',
    year: 2025,
  ),
  'americas': CircuitRaceLapRecord(
    driver: 'Charles Leclerc',
    lapTime: '1:36.169',
    year: 2019,
  ),
  'rodriguez': CircuitRaceLapRecord(
    driver: 'Valtteri Bottas',
    lapTime: '1:17.774',
    year: 2021,
  ),
  'interlagos': CircuitRaceLapRecord(
    driver: 'Valtteri Bottas',
    lapTime: '1:10.540',
    year: 2018,
  ),
  'vegas': CircuitRaceLapRecord(
    driver: 'Max Verstappen',
    lapTime: '1:33.365',
    year: 2025,
  ),
  'losail': CircuitRaceLapRecord(
    driver: 'Lando Norris',
    lapTime: '1:22.384',
    year: 2024,
  ),
  'yas_marina': CircuitRaceLapRecord(
    driver: 'Kevin Magnussen',
    lapTime: '1:25.637',
    year: 2024,
  ),
};
