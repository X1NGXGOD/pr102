class Note {
  final String fileName;
  final String title;
  final String content;
  final DateTime lastModified;
  final int size;

  Note({
    required this.fileName,
    required this.title,
    required this.content,
    required this.lastModified,
    required this.size,
  });

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
