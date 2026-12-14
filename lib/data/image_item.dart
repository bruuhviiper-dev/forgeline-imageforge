class ImageItem {
  final String id;
  final String originalPath;
  final String outputPath;
  final String operation;
  final DateTime createdAt;

  const ImageItem({
    required this.id,
    required this.originalPath,
    required this.outputPath,
    required this.operation,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'original_path': originalPath,
    'output_path': outputPath,
    'operation': operation,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  factory ImageItem.fromMap(Map<String, dynamic> m) => ImageItem(
    id: m['id'] as String,
    originalPath: m['original_path'] as String,
    outputPath: m['output_path'] as String,
    operation: m['operation'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
  );
}
