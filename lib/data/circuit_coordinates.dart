/// The coordinates of the circuits of the app.
///
/// The values are read from the circuit table of the racing data service the
/// application already uses for the schedule, on 2026-12-08. The official
/// race pages do not publish coordinates, so a race that only the official
/// site knows would otherwise carry no position at all.
///
/// The table is a constant, so every race of a circuit shows the same
/// position and no request is needed to show it.
class CircuitCoordinates {
  const CircuitCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

/// The coordinates of the circuit [circuitId].
///
/// Returns null for a circuit that the table does not know, so the app says
/// that the position is not verified instead of guessing one.
CircuitCoordinates? circuitCoordinatesFor(String circuitId) =>
    _coordinates[circuitId];

const _coordinates = <String, CircuitCoordinates>{
  'albert_park': CircuitCoordinates(latitude: -37.8497, longitude: 144.968),
  'shanghai': CircuitCoordinates(latitude: 31.3389, longitude: 121.22),
  'suzuka': CircuitCoordinates(latitude: 34.8431, longitude: 136.541),
  'miami': CircuitCoordinates(latitude: 25.9581, longitude: -80.2389),
  'villeneuve': CircuitCoordinates(latitude: 45.5, longitude: -73.5228),
  'monaco': CircuitCoordinates(latitude: 43.7347, longitude: 7.42056),
  'catalunya': CircuitCoordinates(latitude: 41.57, longitude: 2.26111),
  'red_bull_ring': CircuitCoordinates(latitude: 47.2197, longitude: 14.7647),
  'silverstone': CircuitCoordinates(latitude: 52.0786, longitude: -1.01694),
  'spa': CircuitCoordinates(latitude: 50.4372, longitude: 5.97139),
  'hungaroring': CircuitCoordinates(latitude: 47.5789, longitude: 19.2486),
  'zandvoort': CircuitCoordinates(latitude: 52.3888, longitude: 4.54092),
  'monza': CircuitCoordinates(latitude: 45.6156, longitude: 9.28111),
  'madring': CircuitCoordinates(latitude: 40.46528, longitude: -3.61528),
  'baku': CircuitCoordinates(latitude: 40.3725, longitude: 49.8533),
  'sepang': CircuitCoordinates(latitude: 2.76083, longitude: 101.738),
  'bahrain': CircuitCoordinates(latitude: 26.0325, longitude: 50.5106),
  'jeddah': CircuitCoordinates(latitude: 21.6319, longitude: 39.1044),
  'portimao': CircuitCoordinates(latitude: 37.227, longitude: -8.6267),
  'istanbul': CircuitCoordinates(latitude: 40.9517, longitude: 29.405),
  'marina_bay': CircuitCoordinates(latitude: 1.2914, longitude: 103.864),
  'americas': CircuitCoordinates(latitude: 30.1328, longitude: -97.6411),
  'rodriguez': CircuitCoordinates(latitude: 19.4042, longitude: -99.0907),
  'interlagos': CircuitCoordinates(latitude: -23.7036, longitude: -46.6997),
  'vegas': CircuitCoordinates(latitude: 36.1147, longitude: -115.173),
  'losail': CircuitCoordinates(latitude: 25.49, longitude: 51.4542),
  'yas_marina': CircuitCoordinates(latitude: 24.4672, longitude: 54.6031),
};
