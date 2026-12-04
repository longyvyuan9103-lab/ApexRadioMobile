import 'package:file_picker/file_picker.dart';

class PickedMedia {
  const PickedMedia({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    required this.uri,
    required this.localPath,
  });

  final String name;
  final String extension;
  final int? sizeBytes;
  final Uri uri;
  final String? localPath;
}

abstract interface class MediaPicker {
  Future<PickedMedia?> pickVideo();
}

class SystemMediaPicker implements MediaPicker {
  const SystemMediaPicker();

  @override
  Future<PickedMedia?> pickVideo() async {
    final file = await FilePicker.pickFile(type: FileType.video);
    if (file == null) return null;
    final size = file.lengthSync() ?? await file.length();
    return PickedMedia(
      name: file.name,
      extension: file.extension ?? '',
      sizeBytes: size,
      uri: file.uri,
      localPath: file.path,
    );
  }
}
