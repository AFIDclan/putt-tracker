import 'package:sqflite/sqflite.dart' hide Batch;
import 'package:path/path.dart';
import '../models/basket.dart';
import '../models/batch.dart';
import '../models/session.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'putt_tracker.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE baskets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        image_path TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date INTEGER NOT NULL,
        basket_id INTEGER,
        wind_level INTEGER,
        notes TEXT,
        is_complete INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        photo_path TEXT,
        FOREIGN KEY (basket_id) REFERENCES baskets(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE batches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        distance REAL NOT NULL,
        throws INTEGER NOT NULL,
        makes INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (session_id) REFERENCES sessions(id)
      )
    ''');
    // Seed a default basket
    await db.insert('baskets', {
      'name': 'Practice Basket',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE baskets ADD COLUMN image_path TEXT');
      await db.execute(
          'ALTER TABLE sessions ADD COLUMN photo_path TEXT');
    }
  }

  // ── Baskets ──────────────────────────────────────────────────────────────

  Future<int> insertBasket(Basket basket) async {
    final db = await database;
    final map = Map<String, dynamic>.from(basket.toMap())..remove('id');
    return db.insert('baskets', map);
  }

  Future<List<Basket>> getBaskets() async {
    final db = await database;
    final rows = await db.query('baskets', orderBy: 'name ASC');
    return rows.map(Basket.fromMap).toList();
  }

  Future<void> updateBasket(Basket basket) async {
    final db = await database;
    await db.update(
      'baskets',
      basket.toMap(),
      where: 'id = ?',
      whereArgs: [basket.id],
    );
  }

  Future<void> deleteBasket(int id) async {
    final db = await database;
    await db.delete('baskets', where: 'id = ?', whereArgs: [id]);
  }

  // ── Sessions ─────────────────────────────────────────────────────────────

  Future<int> insertSession(Session session) async {
    final db = await database;
    final map = Map<String, dynamic>.from(session.toMap())..remove('id');
    return db.insert('sessions', map);
  }

  Future<void> updateSession(Session session) async {
    final db = await database;
    await db.update(
      'sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<List<Session>> getSessions() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.*, b.name AS basket_name
      FROM sessions s
      LEFT JOIN baskets b ON s.basket_id = b.id
      WHERE s.is_complete = 1
      ORDER BY s.date DESC
    ''');
    final result = <Session>[];
    for (final row in rows) {
      final batches = await getBatchesForSession(row['id'] as int);
      result.add(Session.fromMap(row, batches: batches));
    }
    return result;
  }

  Future<void> deleteSession(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn
          .delete('batches', where: 'session_id = ?', whereArgs: [id]);
      await txn.delete('sessions', where: 'id = ?', whereArgs: [id]);
    });
  }

  // ── Batches ───────────────────────────────────────────────────────────────

  Future<int> insertBatch(Batch batch) async {
    final db = await database;
    final map = Map<String, dynamic>.from(batch.toMap())..remove('id');
    return db.insert('batches', map);
  }

  Future<List<Batch>> getBatchesForSession(int sessionId) async {
    final db = await database;
    final rows = await db.query(
      'batches',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'created_at ASC',
    );
    return rows.map(Batch.fromMap).toList();
  }

  Future<void> deleteBatch(int id) async {
    final db = await database;
    await db.delete('batches', where: 'id = ?', whereArgs: [id]);
  }
}
