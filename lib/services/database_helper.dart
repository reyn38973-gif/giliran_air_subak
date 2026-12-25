import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import 'subak_repository.dart';

/// Implementasi penyimpanan lokal berbasis SQLite (`sqflite`) offline-first.
class DatabaseHelper implements SubakRepository {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'giliran_air_subak.db';
  static const int _dbVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Rapikan urutan duplikat yang mungkin terlanjur tersimpan di v1
      // sebelum memasang UNIQUE index pada kolom urutan_giliran.
      final List<Map<String, dynamic>> rows = await db.query(
        'petak_sawah',
        columns: ['id', 'urutan_giliran'],
        orderBy: 'urutan_giliran ASC, id ASC',
      );
      final Set<int> dipakai = <int>{};
      int maxUrutan = 0;
      for (final Map<String, dynamic> row in rows) {
        final int urutan = row['urutan_giliran'] as int;
        if (urutan > maxUrutan) maxUrutan = urutan;
      }
      for (final Map<String, dynamic> row in rows) {
        final int id = row['id'] as int;
        final int urutan = row['urutan_giliran'] as int;
        if (!dipakai.add(urutan)) {
          maxUrutan++;
          await db.update(
            'petak_sawah',
            {'urutan_giliran': maxUrutan},
            where: 'id = ?',
            whereArgs: [id],
          );
          dipakai.add(maxUrutan);
        }
      }
      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_petak_sawah_urutan_unique
        ON petak_sawah(urutan_giliran)
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE musim_tanam (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_musim TEXT NOT NULL,
        tanggal_mulai TEXT NOT NULL,
        tanggal_selesai TEXT,
        is_aktif INTEGER NOT NULL DEFAULT 0,
        catatan TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE petak_sawah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_petani TEXT NOT NULL,
        nama_petak TEXT NOT NULL,
        blok_tempek TEXT NOT NULL,
        luas_are REAL NOT NULL CHECK(luas_are > 0),
        urutan_giliran INTEGER NOT NULL UNIQUE CHECK(urutan_giliran >= 1),
        is_aktif INTEGER NOT NULL DEFAULT 1,
        catatan TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE jadwal_giliran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        musim_tanam_id INTEGER NOT NULL,
        kode_siklus TEXT NOT NULL,
        petak_id INTEGER NOT NULL,
        urutan_slot INTEGER NOT NULL,
        luas_saat_jadwal REAL NOT NULL,
        durasi_menit INTEGER NOT NULL,
        waktu_mulai TEXT NOT NULL,
        waktu_selesai TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'terjadwal',
        catatan TEXT,
        FOREIGN KEY (musim_tanam_id) REFERENCES musim_tanam(id) ON DELETE CASCADE,
        FOREIGN KEY (petak_id) REFERENCES petak_sawah(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tagihan_iuran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        musim_tanam_id INTEGER NOT NULL,
        petak_id INTEGER NOT NULL,
        luas_are REAL NOT NULL,
        nominal_iuran INTEGER NOT NULL,
        tanggal_jatuh_tempo TEXT NOT NULL,
        status_bayar TEXT NOT NULL DEFAULT 'belum_lunas',
        tanggal_bayar TEXT,
        catatan TEXT,
        FOREIGN KEY (musim_tanam_id) REFERENCES musim_tanam(id) ON DELETE CASCADE,
        FOREIGN KEY (petak_id) REFERENCES petak_sawah(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE pelanggaran_air (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        musim_tanam_id INTEGER NOT NULL,
        petak_id INTEGER NOT NULL,
        pelanggaran_ke INTEGER NOT NULL CHECK(pelanggaran_ke >= 1),
        nominal_denda INTEGER NOT NULL,
        jenis_pelanggaran TEXT NOT NULL,
        tanggal_pelanggaran TEXT NOT NULL,
        status_bayar TEXT NOT NULL DEFAULT 'belum_lunas',
        catatan TEXT,
        FOREIGN KEY (musim_tanam_id) REFERENCES musim_tanam(id) ON DELETE CASCADE,
        FOREIGN KEY (petak_id) REFERENCES petak_sawah(id) ON DELETE CASCADE
      )
    ''');

    // Seed 1 musim tanam default agar aplikasi langsung siap digunakan.
    final DateTime now = DateTime.now();
    await db.insert('musim_tanam', {
      'nama_musim': 'MT I ${now.year} (Rendeng)',
      'tanggal_mulai': DateTime(
        now.year,
        now.month,
        1,
      ).toIso8601String().split('T').first,
      'is_aktif': 1,
      'catatan': 'Musim tanam awal otomatis',
    });
  }

  // ==================== MUSIM TANAM ====================

  @override
  Future<List<MusimTanam>> getAllMusimTanam() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'musim_tanam',
      orderBy: 'is_aktif DESC, id DESC',
    );
    return rows.map(MusimTanam.fromMap).toList();
  }

  @override
  Future<int> insertMusimTanam(MusimTanam musim) async {
    final Database db = await database;
    return db.transaction((txn) async {
      if (musim.isAktif) {
        await txn.update('musim_tanam', {'is_aktif': 0});
      }
      return txn.insert('musim_tanam', musim.toMap());
    });
  }

  @override
  Future<void> setMusimAktif(int musimId) async {
    final Database db = await database;
    await db.transaction((txn) async {
      await txn.update('musim_tanam', {'is_aktif': 0});
      await txn.update(
        'musim_tanam',
        {'is_aktif': 1},
        where: 'id = ?',
        whereArgs: [musimId],
      );
    });
  }

  @override
  Future<int> deleteMusimTanam(int id) async {
    final Database db = await database;
    return db.delete('musim_tanam', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== PETAK SAWAH ====================

  @override
  Future<List<PetakSawah>> getAllPetak() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'petak_sawah',
      orderBy: 'urutan_giliran ASC, id ASC',
    );
    return rows.map(PetakSawah.fromMap).toList();
  }

  @override
  Future<int> insertPetak(PetakSawah petak) async {
    final Database db = await database;
    try {
      return await db.insert('petak_sawah', petak.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateUrutanException(petak.urutanGiliran);
      }
      rethrow;
    }
  }

  @override
  Future<int> updatePetak(PetakSawah petak) async {
    final Database db = await database;
    try {
      return await db.update(
        'petak_sawah',
        petak.toMap(),
        where: 'id = ?',
        whereArgs: [petak.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateUrutanException(petak.urutanGiliran);
      }
      rethrow;
    }
  }

  @override
  Future<int> deletePetak(int id) async {
    final Database db = await database;
    return db.delete('petak_sawah', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== JADWAL GILIRAN ====================

  @override
  Future<List<JadwalGiliran>> getJadwalByMusim(int musimTanamId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'jadwal_giliran',
      where: 'musim_tanam_id = ?',
      whereArgs: [musimTanamId],
      orderBy: 'urutan_slot ASC, id ASC',
    );
    return rows.map(JadwalGiliran.fromMap).toList();
  }

  @override
  Future<void> replaceJadwalMusim(
    int musimTanamId,
    List<JadwalGiliran> daftarSlot,
  ) async {
    final Database db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'jadwal_giliran',
        where: 'musim_tanam_id = ?',
        whereArgs: [musimTanamId],
      );
      for (final JadwalGiliran slot in daftarSlot) {
        await txn.insert('jadwal_giliran', slot.toMap());
      }
    });
  }

  @override
  Future<int> updateJadwal(JadwalGiliran jadwal) async {
    final Database db = await database;
    return db.update(
      'jadwal_giliran',
      jadwal.toMap(),
      where: 'id = ?',
      whereArgs: [jadwal.id],
    );
  }

  @override
  Future<void> deleteJadwalByMusim(int musimTanamId) async {
    final Database db = await database;
    await db.delete(
      'jadwal_giliran',
      where: 'musim_tanam_id = ?',
      whereArgs: [musimTanamId],
    );
  }

  // ==================== TAGIHAN IURAN ====================

  @override
  Future<List<TagihanIuran>> getTagihanByMusim(int musimTanamId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'tagihan_iuran',
      where: 'musim_tanam_id = ?',
      whereArgs: [musimTanamId],
      orderBy: 'status_bayar ASC, tanggal_jatuh_tempo ASC, id DESC',
    );
    return rows.map(TagihanIuran.fromMap).toList();
  }

  @override
  Future<int> insertTagihan(TagihanIuran tagihan) async {
    final Database db = await database;
    return db.insert('tagihan_iuran', tagihan.toMap());
  }

  @override
  Future<int> updateTagihan(TagihanIuran tagihan) async {
    final Database db = await database;
    return db.update(
      'tagihan_iuran',
      tagihan.toMap(),
      where: 'id = ?',
      whereArgs: [tagihan.id],
    );
  }

  @override
  Future<int> deleteTagihan(int id) async {
    final Database db = await database;
    return db.delete('tagihan_iuran', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== PELANGGARAN AIR ====================

  @override
  Future<List<PelanggaranAir>> getPelanggaranByMusim(int musimTanamId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'pelanggaran_air',
      where: 'musim_tanam_id = ?',
      whereArgs: [musimTanamId],
      orderBy: 'tanggal_pelanggaran DESC, id DESC',
    );
    return rows.map(PelanggaranAir.fromMap).toList();
  }

  @override
  Future<int> insertPelanggaran(PelanggaranAir pelanggaran) async {
    final Database db = await database;
    return db.insert('pelanggaran_air', pelanggaran.toMap());
  }

  @override
  Future<int> updatePelanggaran(PelanggaranAir pelanggaran) async {
    final Database db = await database;
    return db.update(
      'pelanggaran_air',
      pelanggaran.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggaran.id],
    );
  }

  @override
  Future<int> deletePelanggaran(int id) async {
    final Database db = await database;
    return db.delete('pelanggaran_air', where: 'id = ?', whereArgs: [id]);
  }
}
