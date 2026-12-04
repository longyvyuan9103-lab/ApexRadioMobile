class ImportedMedia {
  const ImportedMedia({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    required this.sourceUri,
    required this.localPath,
    required this.importedAt,
  });

  final String name;
  final String extension;
  final int? sizeBytes;
  final Uri sourceUri;
  final String? localPath;
  final DateTime importedAt;

  String get sizeLabel {
    final bytes = sizeBytes;
    if (bytes == null) return '大小未知';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
