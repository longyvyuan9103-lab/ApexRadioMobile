import 'package:flutter/foundation.dart';

import '../domain/race.dart';
import 'race_repository.dart';

enum ScheduleLoadStatus { initial, loading, ready, error }

class ScheduleController extends ChangeNotifier {
  ScheduleController(this._repository);

  final RaceRepository _repository;
  ScheduleLoadStatus _status = ScheduleLoadStatus.initial;
  SeasonData? _data;
  String? _errorMessage;
  int _generation = 0;
  bool _disposed = false;

  ScheduleLoadStatus get status => _status;
  SeasonData? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ScheduleLoadStatus.loading;

  Future<void> load({bool force = false}) async {
    if (isLoading || (!force && _data != null) || _disposed) return;
    final generation = ++_generation;
    _status = ScheduleLoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchCurrentSeason();
      if (_disposed || generation != _generation) return;
      _data = result;
      _status = ScheduleLoadStatus.ready;
    } on RaceDataException catch (error) {
      if (_disposed || generation != _generation) return;
      _status = ScheduleLoadStatus.error;
      _errorMessage = error.message;
    } on Object {
      if (_disposed || generation != _generation) return;
      _status = ScheduleLoadStatus.error;
      _errorMessage = '赛程加载失败，请稍后重试。';
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _repository.dispose();
    super.dispose();
  }
}
