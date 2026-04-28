import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'study_swap.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    // Relational Table for Watchlist
    await db.execute('''
      CREATE TABLE watchlist(
        id TEXT PRIMARY KEY,
        title TEXT,
        content TEXT,
        label TEXT,
        price TEXT,
        contactInfo TEXT,
        imagePath TEXT,
        userId TEXT
      )
    ''');
  }

  // CRUD: Create (Add to Watchlist)
  Future<int> addToWatchlist(Map<String, dynamic> item) async {
    Database db = await database;
    return await db.insert('watchlist', item, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // CRUD: Read (Fetch Watchlist)
  Future<List<Map<String, dynamic>>> getWatchlist(String email) async {
    Database db = await database;
    return await db.query('watchlist', where: 'userId = ?', whereArgs: [email]);
  }

  // CRUD: Delete (Remove from Watchlist)
  Future<int> removeFromWatchlist(String id) async {
    Database db = await database;
    return await db.delete('watchlist', where: 'id = ?', whereArgs: [id]);
  }
}