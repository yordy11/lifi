import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:lifi/core/constants/app_constants.dart';

/// Singleton SQLite database helper.
class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, 'lifi_smart_link.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $kTableMessages (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        content     TEXT    NOT NULL,
        direction   TEXT    NOT NULL,
        status      TEXT    NOT NULL,
        timestamp   INTEGER NOT NULL,
        packet_num  INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE $kTableTransfers (
        id                INTEGER PRIMARY KEY AUTOINCREMENT,
        type              TEXT    NOT NULL,
        direction         TEXT    NOT NULL,
        status            TEXT    NOT NULL,
        file_path         TEXT,
        timestamp         INTEGER NOT NULL,
        size_bytes        INTEGER DEFAULT 0,
        transferred_bytes INTEGER DEFAULT 0,
        error_message     TEXT
      )
    ''');
  }
}
