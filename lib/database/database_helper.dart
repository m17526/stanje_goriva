// database/database_helper.dart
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
      try {
        await db.execute(
          'ALTER TABLE stanje_goriva ADD COLUMN otpremnice TEXT NOT NULL DEFAULT ""',
        );
      } catch (e) {
        // Kolona već postoji — ignoriraj
        print('Kolona otpremnice već postoji: $e');
      }
    }
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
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
        otpremnice TEXT NOT NULL DEFAULT ""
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
          stanjeBlagajne: item['stanjeBlagajne']?.toDouble() ?? 0.0,
          otpremnice: item['otpremnice'] ?? [],
        );
        await create(stanje);
      }
    }
  }

  Future<int> create(StanjeGoriva stanje) async {
    final db = await instance.database;
    final map = stanje.toMap();
    map.remove('id'); // izbjegni konflikt jer je autoincrement
    return await db.insert(
      'stanje_goriva',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<StanjeGoriva>> readAll() async {
    final db = await instance.database;
    final result = await db.query('stanje_goriva', orderBy: 'id ASC');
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

  /// 🔹 Dohvaća otpremnice za određenu vrstu goriva
  Future<List<double>> getOtpremniceByGorivo(String gorivo) async {
    final db = await instance.database;
    final result = await db.query(
      'stanje_goriva',
      columns: ['otpremnice'],
      where: 'gorivo = ?',
      whereArgs: [gorivo],
      limit:
          1, // uzimamo samo prvi zapis jer su otpremnice iste za sve agregate
    );

    if (result.isEmpty) return [];

    final otpremniceStr = result.first['otpremnice'] as String? ?? '';
    if (otpremniceStr.trim().isEmpty) return [];

    try {
      return otpremniceStr
          .split(',')
          .where((e) => e.trim().isNotEmpty)
          .map((e) => double.parse(e.trim()))
          .toList();
    } catch (e) {
      print('Greška pri parsiranju otpremnica: $e');
      return [];
    }
  }

  /// 🔹 Sprema otpremnice za sve agregate s istom vrstom goriva
  Future<int> saveOtpremniceByGorivo(
    String gorivo,
    List<double> otpremnice,
  ) async {
    final db = await instance.database;
    final otpremniceStr = otpremnice.isEmpty ? '' : otpremnice.join(',');

    return await db.update(
      'stanje_goriva',
      {'otpremnice': otpremniceStr},
      where: 'gorivo = ?',
      whereArgs: [gorivo],
    );
  }

  /// 🔹 Dodaje novu otpremnicu za sve agregate s istom vrstom goriva
  Future<int> addOtpremnica(String gorivo, double kolicina) async {
    final otpremnice = await getOtpremniceByGorivo(gorivo);
    otpremnice.add(kolicina);
    return await saveOtpremniceByGorivo(gorivo, otpremnice);
  }

  /// 🔹 Briše otpremnicu na određenom indeksu za vrstu goriva
  Future<int> deleteOtpremnica(String gorivo, int index) async {
    final otpremnice = await getOtpremniceByGorivo(gorivo);
    if (index >= 0 && index < otpremnice.length) {
      otpremnice.removeAt(index);
      return await saveOtpremniceByGorivo(gorivo, otpremnice);
    }
    return 0;
  }

  /// 🔹 Briše sve otpremnice za vrstu goriva
  Future<int> clearOtpremnice(String gorivo) async {
    return await saveOtpremniceByGorivo(gorivo, []);
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
