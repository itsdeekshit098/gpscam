import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/photo_record.dart';
import '../utils/constants.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  // Reactivity notifier to trigger UI updates automatically
  static final ValueNotifier<int> dbUpdateNotifier = ValueNotifier<int>(0);

  // Reactivity notifier to track background processing count
  static final ValueNotifier<bool> isProcessingPhoto = ValueNotifier<bool>(false);
  static int _processingCount = 0;

  static void incrementProcessing() {
    _processingCount++;
    isProcessingPhoto.value = _processingCount > 0;
  }

  static void decrementProcessing() {
    if (_processingCount > 0) {
      _processingCount--;
    }
    isProcessingPhoto.value = _processingCount > 0;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), AppConstants.dbName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.dbPhotosTable}(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        filePath TEXT,
        category TEXT,
        driverName TEXT,
        latitude REAL,
        longitude REAL,
        address TEXT,
        timestamp TEXT,
        createdAt TEXT
      )
    ''');
  }

  Future<int> insertPhoto(PhotoRecord photo) async {
    final db = await database;
    final id = await db.insert(
      AppConstants.dbPhotosTable,
      photo.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    dbUpdateNotifier.value++;
    return id;
  }

  Future<List<PhotoRecord>> getAllPhotos() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppConstants.dbPhotosTable,
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) {
      return PhotoRecord.fromMap(maps[i]);
    });
  }

  Future<List<PhotoRecord>> getPhotosByCategory(String category) async {
    if (category == 'All') return getAllPhotos();
    
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppConstants.dbPhotosTable,
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) {
      return PhotoRecord.fromMap(maps[i]);
    });
  }

  Future<void> deletePhoto(int id) async {
    final db = await database;
    await db.delete(
      AppConstants.dbPhotosTable,
      where: 'id = ?',
      whereArgs: [id],
    );
    dbUpdateNotifier.value++;
  }

  Future<void> deletePhotos(List<int> ids) async {
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      batch.delete(
        AppConstants.dbPhotosTable,
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
    dbUpdateNotifier.value++;
  }

  Future<void> updatePhotoPath(int id, String newPath) async {
    final db = await database;
    await db.update(
      AppConstants.dbPhotosTable,
      {'filePath': newPath},
      where: 'id = ?',
      whereArgs: [id],
    );
    dbUpdateNotifier.value++;
  }
}
