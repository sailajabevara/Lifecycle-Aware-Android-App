import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../utils/constants.dart';

/// Wraps a single SQLite database (app.db) containing the app_state table
/// used to persist arbitrary key/value UI state (form values, scroll
/// positions, etc.) so it survives process death.
class StateDatabase {
  StateDatabase._internal();
  static final StateDatabase instance = StateDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.databaseName);
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ${AppConstants.appStateTable} (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            state_key TEXT NOT NULL UNIQUE,
            state_value TEXT NOT NULL,
            last_updated INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  /// Inserts or updates (upsert) a single key/value pair.
  Future<void> saveState(String key, String value) async {
    final db = await database;
    await db.insert(
      AppConstants.appStateTable,
      {
        'state_key': key,
        'state_value': value,
        'last_updated': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getState(String key) async {
    final db = await database;
    final rows = await db.query(
      AppConstants.appStateTable,
      where: 'state_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['state_value'] as String;
  }

  Future<Map<String, String>> getAllState() async {
    final db = await database;
    final rows = await db.query(AppConstants.appStateTable);
    return {
      for (final row in rows)
        row['state_key'] as String: row['state_value'] as String,
    };
  }

  Future<void> deleteState(String key) async {
    final db = await database;
    await db.delete(
      AppConstants.appStateTable,
      where: 'state_key = ?',
      whereArgs: [key],
    );
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete(AppConstants.appStateTable);
  }
}
