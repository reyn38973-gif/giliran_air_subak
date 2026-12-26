import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import 'subak_logic.dart';
import 'subak_repository.dart';

/// Implementasi penyimpanan lokal berbasis SQLite (`sqflite`) offline-first.
class DatabaseHelper implements SubakRepository {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'giliran_air_subak.db';
  static const int _dbVersion = 3;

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

    await _buatSemuaUniqueIndex(db);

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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _rapikanDuplikatUrutanPetak(db);
      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_petak_sawah_urutan_unique
        ON petak_sawah(urutan_giliran)
      ''');
    }

    if (oldVersion < 3) {
      await _rapikanDuplikatNamaPetak(db);
      await _rapikanDuplikatNamaMusim(db);
      await _rapikanDuplikatTagihan(db);
      await _rapikanDuplikatJadwal(db);
      await _rapikanUrutanPelanggaranSemua(db);
      await _buatSemuaUniqueIndex(db);
    }
  }

  Future<void> _buatSemuaUniqueIndex(Database db) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_petak_sawah_urutan_unique
      ON petak_sawah(urutan_giliran)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_petak_sawah_nama_unique
      ON petak_sawah(LOWER(TRIM(nama_petak)))
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_musim_tanam_nama_unique
      ON musim_tanam(LOWER(TRIM(nama_musim)))
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_tagihan_iuran_musim_petak_unique
      ON tagihan_iuran(musim_tanam_id, petak_id)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_jadwal_giliran_siklus_petak_unique
      ON jadwal_giliran(LOWER(TRIM(kode_siklus)), petak_id)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_jadwal_giliran_musim_petak_unique
      ON jadwal_giliran(musim_tanam_id, petak_id)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_pelanggaran_air_urutan_unique
      ON pelanggaran_air(musim_tanam_id, petak_id, pelanggaran_ke)
    ''');
  }

  Future<void> _rapikanDuplikatUrutanPetak(Database db) async {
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
  }

  Future<void> _rapikanDuplikatNamaPetak(Database db) async {
    final List<Map<String, dynamic>> rows = await db.query(
      'petak_sawah',
      columns: ['id', 'nama_petak'],
      orderBy: 'id ASC',
    );
    final Set<String> dipakai = <String>{};
    for (final Map<String, dynamic> row in rows) {
      final int id = row['id'] as int;
      final String asli = (row['nama_petak'] as String).trim();
      String kandidat = asli.isEmpty ? 'Petak $id' : asli;
      int nomor = 2;
      while (!dipakai.add(SubakLogic.normalisasiTeks(kandidat))) {
        kandidat = '$asli ($nomor)';
        nomor++;
      }
      if (kandidat != row['nama_petak']) {
        await db.update(
          'petak_sawah',
          {'nama_petak': kandidat},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  Future<void> _rapikanDuplikatNamaMusim(Database db) async {
    final List<Map<String, dynamic>> rows = await db.query(
      'musim_tanam',
      columns: ['id', 'nama_musim'],
      orderBy: 'id ASC',
    );
    final Set<String> dipakai = <String>{};
    for (final Map<String, dynamic> row in rows) {
      final int id = row['id'] as int;
      final String asli = (row['nama_musim'] as String).trim();
      String kandidat = asli.isEmpty ? 'Musim $id' : asli;
      int nomor = 2;
      while (!dipakai.add(SubakLogic.normalisasiTeks(kandidat))) {
        kandidat = '$asli ($nomor)';
        nomor++;
      }
      if (kandidat != row['nama_musim']) {
        await db.update(
          'musim_tanam',
          {'nama_musim': kandidat},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  Future<void> _rapikanDuplikatTagihan(Database db) async {
    final List<Map<String, dynamic>> rows = await db.query(
      'tagihan_iuran',
      columns: ['id', 'musim_tanam_id', 'petak_id', 'status_bayar'],
      orderBy: "CASE WHEN status_bayar = 'lunas' THEN 0 ELSE 1 END, id DESC",
    );
    final Set<String> dipakai = <String>{};
    for (final Map<String, dynamic> row in rows) {
      final String kunci = '${row['musim_tanam_id']}-${row['petak_id']}';
      if (!dipakai.add(kunci)) {
        await db.delete(
          'tagihan_iuran',
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }
  }

  Future<void> _rapikanDuplikatJadwal(Database db) async {
    final List<Map<String, dynamic>> rows = await db.query(
      'jadwal_giliran',
      columns: ['id', 'musim_tanam_id', 'kode_siklus', 'petak_id'],
      orderBy: 'id ASC',
    );
    final Set<String> kunciMusimPetak = <String>{};
    final Map<String, int> kodeKeMusim = <String, int>{};

    for (final Map<String, dynamic> row in rows) {
      final int id = row['id'] as int;
      final int musimId = row['musim_tanam_id'] as int;
      final int petakId = row['petak_id'] as int;
      String kode = (row['kode_siklus'] as String).trim();

      if (!kunciMusimPetak.add('$musimId-$petakId')) {
        await db.delete('jadwal_giliran', where: 'id = ?', whereArgs: [id]);
        continue;
      }

      final String kodeNorm = SubakLogic.normalisasiTeks(kode);
      if (kodeKeMusim.containsKey(kodeNorm) &&
          kodeKeMusim[kodeNorm] != musimId) {
        kode = '$kode-M$musimId';
        await db.update(
          'jadwal_giliran',
          {'kode_siklus': kode},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      kodeKeMusim[SubakLogic.normalisasiTeks(kode)] = musimId;
    }
  }

  Future<void> _rapikanUrutanPelanggaranSemua(Database db) async {
    final List<Map<String, dynamic>> rows = await db.query(
      'pelanggaran_air',
      orderBy:
          'musim_tanam_id ASC, petak_id ASC, tanggal_pelanggaran ASC, id ASC',
    );
    final Map<String, List<PelanggaranAir>> grup =
        <String, List<PelanggaranAir>>{};
    for (final Map<String, dynamic> row in rows) {
      final PelanggaranAir p = PelanggaranAir.fromMap(row);
      grup.putIfAbsent('${p.musimTanamId}-${p.petakId}', () => []).add(p);
    }

    for (final List<PelanggaranAir> daftar in grup.values) {
      final List<PelanggaranAir> terurut = SubakLogic.urutkanUlangPelanggaran(
        daftar,
      );
      // Offset sementara agar update urutan tidak bentrok saat ada UNIQUE index.
      for (int i = 0; i < terurut.length; i++) {
        await db.update(
          'pelanggaran_air',
          {'pelanggaran_ke': 100000 + i},
          where: 'id = ?',
          whereArgs: [terurut[i].id],
        );
      }
      for (final PelanggaranAir item in terurut) {
        await db.update(
          'pelanggaran_air',
          {
            'pelanggaran_ke': item.pelanggaranKe,
            'nominal_denda': item.nominalDenda,
          },
          where: 'id = ?',
          whereArgs: [item.id],
        );
      }
    }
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
    final MusimTanam bersih = musim.copyWith(
      namaMusim: musim.namaMusim.trim(),
      catatan: musim.catatan?.trim().isEmpty == true
          ? null
          : musim.catatan?.trim(),
      clearCatatan: musim.catatan?.trim().isEmpty == true,
    );
    try {
      return await db.transaction((txn) async {
        if (bersih.isAktif) {
          await txn.update('musim_tanam', {'is_aktif': 0});
        }
        return txn.insert('musim_tanam', bersih.toMap());
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateMusimException(bersih.namaMusim);
      }
      rethrow;
    }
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
    return db.transaction((txn) async {
      final List<Map<String, dynamic>> semua = await txn.query(
        'musim_tanam',
        orderBy: 'id DESC',
      );
      if (semua.length <= 1) {
        throw const MusimAktifException(
          'Tidak dapat menghapus satu-satunya musim tanam yang tersedia',
        );
      }

      final bool yangDihapusAktif = semua.any(
        (m) => m['id'] == id && (m['is_aktif'] as int? ?? 0) == 1,
      );

      final int deleted = await txn.delete(
        'musim_tanam',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (yangDihapusAktif) {
        final Map<String, dynamic> pengganti = semua.firstWhere(
          (m) => m['id'] != id,
        );
        await txn.update(
          'musim_tanam',
          {'is_aktif': 1},
          where: 'id = ?',
          whereArgs: [pengganti['id']],
        );
      }
      return deleted;
    });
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
    final PetakSawah bersih = _normalisasiPetak(petak);
    try {
      return await db.insert('petak_sawah', bersih.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw _petakanUniqueErrorPetak(e, bersih);
      }
      rethrow;
    }
  }

  @override
  Future<int> updatePetak(PetakSawah petak) async {
    final Database db = await database;
    final PetakSawah bersih = _normalisasiPetak(petak);
    try {
      return await db.update(
        'petak_sawah',
        bersih.toMap(),
        where: 'id = ?',
        whereArgs: [bersih.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw _petakanUniqueErrorPetak(e, bersih);
      }
      rethrow;
    }
  }

  PetakSawah _normalisasiPetak(PetakSawah petak) {
    final String? catatanBersih = petak.catatan?.trim().isEmpty == true
        ? null
        : petak.catatan?.trim();
    return petak.copyWith(
      namaPetani: petak.namaPetani.trim(),
      namaPetak: petak.namaPetak.trim(),
      blokTempek: petak.blokTempek.trim(),
      catatan: catatanBersih,
      clearCatatan: catatanBersih == null,
    );
  }

  DuplicateDataException _petakanUniqueErrorPetak(
    DatabaseException e,
    PetakSawah petak,
  ) {
    final String msg = e.toString().toLowerCase();
    if (msg.contains('nama_petak') || msg.contains('idx_petak_sawah_nama')) {
      return DuplicateNamaPetakException(petak.namaPetak);
    }
    return DuplicateUrutanException(petak.urutanGiliran);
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
  Future<bool> isKodeSiklusDipakaiMusimLain(
    String kodeSiklus, {
    required int musimTanamId,
  }) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'jadwal_giliran',
      columns: ['id'],
      where: 'LOWER(TRIM(kode_siklus)) = ? AND musim_tanam_id != ?',
      whereArgs: [SubakLogic.normalisasiTeks(kodeSiklus), musimTanamId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> replaceJadwalMusim(
    int musimTanamId,
    List<JadwalGiliran> daftarSlot,
  ) async {
    final Database db = await database;
    try {
      await db.transaction((txn) async {
        await txn.delete(
          'jadwal_giliran',
          where: 'musim_tanam_id = ?',
          whereArgs: [musimTanamId],
        );
        for (final JadwalGiliran slot in daftarSlot) {
          await txn.insert(
            'jadwal_giliran',
            slot.copyWith(kodeSiklus: slot.kodeSiklus.trim()).toMap(),
          );
        }
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const DuplicateJadwalException();
      }
      rethrow;
    }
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
    try {
      return await db.insert('tagihan_iuran', tagihan.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const DuplicateTagihanException();
      }
      rethrow;
    }
  }

  @override
  Future<int> updateTagihan(TagihanIuran tagihan) async {
    final Database db = await database;
    try {
      return await db.update(
        'tagihan_iuran',
        tagihan.toMap(),
        where: 'id = ?',
        whereArgs: [tagihan.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const DuplicateTagihanException();
      }
      rethrow;
    }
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
    return db.transaction((txn) async {
      // Hitung ulang nomor pelanggaran langsung di DB agar selalu konsisten
      // walau terjadi klik cepat.
      final List<Map<String, dynamic>> existing = await txn.query(
        'pelanggaran_air',
        columns: ['id'],
        where: 'musim_tanam_id = ? AND petak_id = ?',
        whereArgs: [pelanggaran.musimTanamId, pelanggaran.petakId],
      );
      final int nomorKonsisten = existing.length + 1;
      final int dendaKonsisten = SubakLogic.hitungDendaPelanggaran(
        nomorKonsisten,
      );
      final PelanggaranAir konsisten = pelanggaran.copyWith(
        pelanggaranKe: nomorKonsisten,
        nominalDenda: dendaKonsisten,
        jenisPelanggaran: pelanggaran.jenisPelanggaran.trim(),
      );
      return txn.insert('pelanggaran_air', konsisten.toMap());
    });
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
    return db.transaction((txn) async {
      final List<Map<String, dynamic>> targetRows = await txn.query(
        'pelanggaran_air',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (targetRows.isEmpty) return 0;

      final int musimId = targetRows.first['musim_tanam_id'] as int;
      final int petakId = targetRows.first['petak_id'] as int;

      final int deleted = await txn.delete(
        'pelanggaran_air',
        where: 'id = ?',
        whereArgs: [id],
      );

      // Urutkan ulang pelanggaran tersisa untuk (musim, petak) agar nomor dan
      // nominal denda progresif tidak pernah loncat atau bentrok.
      final List<Map<String, dynamic>> sisaRows = await txn.query(
        'pelanggaran_air',
        where: 'musim_tanam_id = ? AND petak_id = ?',
        whereArgs: [musimId, petakId],
        orderBy: 'tanggal_pelanggaran ASC, id ASC',
      );
      if (sisaRows.isNotEmpty) {
        final List<PelanggaranAir> terurut = SubakLogic.urutkanUlangPelanggaran(
          sisaRows.map(PelanggaranAir.fromMap).toList(),
        );
        for (int i = 0; i < terurut.length; i++) {
          await txn.update(
            'pelanggaran_air',
            {'pelanggaran_ke': 100000 + i},
            where: 'id = ?',
            whereArgs: [terurut[i].id],
          );
        }
        for (final PelanggaranAir item in terurut) {
          await txn.update(
            'pelanggaran_air',
            {
              'pelanggaran_ke': item.pelanggaranKe,
              'nominal_denda': item.nominalDenda,
            },
            where: 'id = ?',
            whereArgs: [item.id],
          );
        }
      }
      return deleted;
    });
  }
}
