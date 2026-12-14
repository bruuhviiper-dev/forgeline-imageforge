import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'image_item.dart';

class ImageRepository {
  Database? _db;

  Future<void> init() async {
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'imageforge.db'),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE image_items (
          id TEXT PRIMARY KEY,
          original_path TEXT NOT NULL,
          output_path TEXT NOT NULL,
          operation TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      '''),
    );
  }

  Future<void> insertItem(ImageItem item) async {
    await _db?.insert('image_items', item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ImageItem>> getAll() async {
    final rows = await _db?.query('image_items',
        orderBy: 'created_at DESC') ?? [];
    return rows.map(ImageItem.fromMap).toList();
  }

  Future<void> deleteItem(String id) async {
    await _db?.delete('image_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    await _db?.delete('image_items');
  }
}
