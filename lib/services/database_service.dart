import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'dairymate.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Milk Records Table
    await db.execute('''
      CREATE TABLE milk_records (
        id TEXT PRIMARY KEY,
        date TEXT UNIQUE,
        cow_day REAL,
        cow_night REAL,
        buffalo_day REAL,
        buffalo_night REAL,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    // Billing Periods Table
    await db.execute('''
      CREATE TABLE billing_periods (
        id TEXT PRIMARY KEY,
        start_date TEXT,
        end_date TEXT,
        cow_day_quantity REAL,
        cow_night_quantity REAL,
        cow_quantity REAL,
        buffalo_day_quantity REAL,
        buffalo_night_quantity REAL,
        buffalo_quantity REAL,
        cow_rate REAL,
        buffalo_rate REAL,
        cow_amount REAL,
        buffalo_amount REAL,
        total_amount REAL,
        daily_records TEXT,
        status TEXT,
        created_at TEXT
      )
    ''');

    // Breeding Records Table
    await db.execute('''
      CREATE TABLE breeding_records (
        id TEXT PRIMARY KEY,
        animal_name TEXT,
        category TEXT,
        breeding_date TEXT,
        expected_calving_date TEXT,
        actual_calving_date TEXT,
        status TEXT,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    // App Settings Table
    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        theme_mode TEXT
      )
    ''');

    // Insert Default Settings
    await db.insert('app_settings', {
      'id': 1,
      'theme_mode': 'system'
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      // Create missing billing_periods table if it doesn't exist
      await db.execute('''
        CREATE TABLE IF NOT EXISTS billing_periods (
          id TEXT PRIMARY KEY,
          start_date TEXT,
          end_date TEXT,
          cow_day_quantity REAL,
          cow_night_quantity REAL,
          cow_quantity REAL,
          buffalo_day_quantity REAL,
          buffalo_night_quantity REAL,
          buffalo_quantity REAL,
          cow_rate REAL,
          buffalo_rate REAL,
          cow_amount REAL,
          buffalo_amount REAL,
          total_amount REAL,
          daily_records TEXT,
          status TEXT,
          created_at TEXT
        )
      ''');
      
      // Drop legacy weekly_bills table if it exists
      await db.execute('DROP TABLE IF EXISTS weekly_bills');
    }
  }

  Future<void> clearAllTables() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('milk_records');
      await txn.delete('breeding_records');
      await txn.delete('billing_periods');
      // We don't necessarily clear app_settings as they are global preferences, 
      // but if needed, we could txn.update('app_settings', {'theme_mode': 'system'});
    });
  }
}
