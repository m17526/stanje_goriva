import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/stanje_goriva_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('stanje_goriva.db');
    return _database!;
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE stanje_goriva ADD COLUMN stanjeBlagajne REAL NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE stanje_goriva ADD COLUMN otpremnice TEXT');
    }
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3, // povećaj verziju
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const typeInt = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const typeText = 'TEXT NOT NULL';
    const typeReal = 'REAL NOT NULL';

    await db.execute('''
    CREATE TABLE stanje_goriva (
      id $typeInt,
      agregat $typeText,
      gorivo $typeText,
      cijena $typeReal,
      staroStanje $typeReal,
      novoStanje $typeReal,
      stanjeBlagajne $typeReal,
      otpremnice TEXT
    )
  ''');
  }

  /// Umetanje inicijalnih podataka iz agregati.dart ako je baza prazna
  Future<void> initDefaultData(List<Map<String, dynamic>> data) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM stanje_goriva'),
    );
    if (count == 0) {
      for (var item in data) {
        final stanje = StanjeGoriva(
          agregat: item['agregat'],
          gorivo: item['gorivo'],
          cijena: item['cijena'].toDouble(),
          staroStanje: item['stanje']['staro'].toDouble(),
          novoStanje: item['stanje']['novo'].toDouble(),
          stanjeBlagajne: item['stanjeBlagajne'].toDouble(),
        );
        await create(stanje);
      }
    }
  }

  Future<int> create(StanjeGoriva stanje) async {
    final db = await instance.database;
    return await db.insert('stanje_goriva', stanje.toMap());
  }

  Future<List<StanjeGoriva>> readAll() async {
    final db = await instance.database;
    const orderBy = 'id ASC';
    final result = await db.query('stanje_goriva', orderBy: orderBy);
    return result.map((json) => StanjeGoriva.fromMap(json)).toList();
  }

  Future<int> update(StanjeGoriva stanje) async {
    final db = await instance.database;
    return db.update(
      'stanje_goriva',
      stanje.toMap(),
      where: 'id = ?',
      whereArgs: [stanje.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete('stanje_goriva', where: 'id = ?', whereArgs: [id]);
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
