import 'package:flutter/foundation.dart';

import '../domain/imported_media.dart';
import 'media_picker.dart';

enum MediaImportStatus { idle, picking, ready, cancelled, error }

class MediaLibraryController extends ChangeNotifier {
  MediaLibraryController(this._picker);

  final MediaPicker _picker;
  final List<ImportedMedia> _items = [];
  MediaImportStatus _status = MediaImportStatus.idle;
  String? _errorMessage;
  int _generation = 0;
  bool _disposed = false;

  List<ImportedMedia> get items => List.unmodifiable(_items);
  MediaImportStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isPicking => _status == MediaImportStatus.picking;

  Future<void> importVideo() async {
    if (isPicking || _disposed) return;
    final generation = ++_generation;
    _status = MediaImportStatus.picking;
    _errorMessage = null;
    notifyListeners();

    try {
      final picked = await _picker.pickVideo();
      if (_disposed || generation != _generation) return;
      if (picked == null) {
        _status = _items.isEmpty
            ? MediaImportStatus.cancelled
            : MediaImportStatus.ready;
        notifyListeners();
        return;
      }
      _items.removeWhere((item) => item.sourceUri == picked.uri);
      _items.insert(
        0,
        ImportedMedia(
          name: picked.name,
          extension: picked.extension,
          sizeBytes: picked.sizeBytes,
          sourceUri: picked.uri,
          localPath: picked.localPath,
          importedAt: DateTime.now(),
        ),
      );
      _status = MediaImportStatus.ready;
    } on Object {
      if (_disposed || generation != _generation) return;
      _status = MediaImportStatus.error;
      _errorMessage = '无法读取所选文件，请检查文件是否可用后重试。';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
