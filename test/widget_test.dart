import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giliran_air_subak/main.dart';
import 'package:giliran_air_subak/models/jadwal_giliran.dart';
import 'package:giliran_air_subak/models/musim_tanam.dart';
import 'package:giliran_air_subak/models/pelanggaran_air.dart';
import 'package:giliran_air_subak/models/petak_sawah.dart';
import 'package:giliran_air_subak/models/tagihan_iuran.dart';
import 'package:giliran_air_subak/providers/subak_provider.dart';
import 'package:giliran_air_subak/services/subak_logic.dart';
import 'package:giliran_air_subak/services/subak_repository.dart';

class InMemorySubakRepository implements SubakRepository {
  int _nextId = 1;
  final List<MusimTanam> _musim = [];
  final List<PetakSawah> _petak = [];
  final List<JadwalGiliran> _jadwal = [];
  final List<TagihanIuran> _tagihan = [];
  final List<PelanggaranAir> _pelanggaran = [];

  @override
  Future<List<MusimTanam>> getAllMusimTanam() async => List.from(_musim);

  @override
  Future<int> insertMusimTanam(MusimTanam musim) async {
    final String norm = SubakLogic.normalisasiTeks(musim.namaMusim);
    final bool duplikat = _musim.any(
      (m) => SubakLogic.normalisasiTeks(m.namaMusim) == norm,
    );
    if (duplikat) {
      throw DuplicateMusimException(musim.namaMusim.trim());
    }
    if (musim.isAktif) {
      for (int i = 0; i < _musim.length; i++) {
        _musim[i] = _musim[i].copyWith(isAktif: false);
      }
    }
    final int id = _nextId++;
    _musim.add(musim.copyWith(id: id, namaMusim: musim.namaMusim.trim()));
    return id;
  }

  @override
  Future<void> setMusimAktif(int musimId) async {
    for (int i = 0; i < _musim.length; i++) {
      _musim[i] = _musim[i].copyWith(isAktif: _musim[i].id == musimId);
    }
  }

  @override
  Future<int> deleteMusimTanam(int id) async {
    if (_musim.length <= 1) {
      throw const MusimAktifException(
        'Tidak dapat menghapus satu-satunya musim tanam yang tersedia',
      );
    }
    final bool hapusAktif = _musim.any((m) => m.id == id && m.isAktif);
    _musim.removeWhere((m) => m.id == id);
    _jadwal.removeWhere((j) => j.musimTanamId == id);
    _tagihan.removeWhere((t) => t.musimTanamId == id);
    _pelanggaran.removeWhere((p) => p.musimTanamId == id);
    if (hapusAktif && _musim.isNotEmpty) {
      _musim[0] = _musim[0].copyWith(isAktif: true);
    }
    return 1;
  }

  @override
  Future<List<PetakSawah>> getAllPetak() async => List.from(_petak);

  @override
  Future<int> insertPetak(PetakSawah petak) async {
    final String namaNorm = SubakLogic.normalisasiTeks(petak.namaPetak);
    if (_petak.any(
      (p) => SubakLogic.normalisasiTeks(p.namaPetak) == namaNorm,
    )) {
      throw DuplicateNamaPetakException(petak.namaPetak.trim());
    }
    if (_petak.any((p) => p.urutanGiliran == petak.urutanGiliran)) {
      throw DuplicateUrutanException(petak.urutanGiliran);
    }
    final int id = _nextId++;
    _petak.add(petak.copyWith(id: id, namaPetak: petak.namaPetak.trim()));
    return id;
  }

  @override
  Future<int> updatePetak(PetakSawah petak) async {
    final String namaNorm = SubakLogic.normalisasiTeks(petak.namaPetak);
    if (_petak.any(
      (p) =>
          SubakLogic.normalisasiTeks(p.namaPetak) == namaNorm &&
          p.id != petak.id,
    )) {
      throw DuplicateNamaPetakException(petak.namaPetak.trim());
    }
    if (_petak.any(
      (p) => p.urutanGiliran == petak.urutanGiliran && p.id != petak.id,
    )) {
      throw DuplicateUrutanException(petak.urutanGiliran);
    }
    final int idx = _petak.indexWhere((p) => p.id == petak.id);
    if (idx >= 0) {
      _petak[idx] = petak.copyWith(namaPetak: petak.namaPetak.trim());
    }
    return 1;
  }

  @override
  Future<int> deletePetak(int id) async {
    _petak.removeWhere((p) => p.id == id);
    _jadwal.removeWhere((j) => j.petakId == id);
    _tagihan.removeWhere((t) => t.petakId == id);
    _pelanggaran.removeWhere((p) => p.petakId == id);
    return 1;
  }

  @override
  Future<List<JadwalGiliran>> getJadwalByMusim(int musimTanamId) async =>
      _jadwal.where((j) => j.musimTanamId == musimTanamId).toList();

  @override
  Future<bool> isKodeSiklusDipakaiMusimLain(
    String kodeSiklus, {
    required int musimTanamId,
  }) async {
    final String norm = SubakLogic.normalisasiTeks(kodeSiklus);
    return _jadwal.any(
      (j) =>
          SubakLogic.normalisasiTeks(j.kodeSiklus) == norm &&
          j.musimTanamId != musimTanamId,
    );
  }

  @override
  Future<void> replaceJadwalMusim(
    int musimTanamId,
    List<JadwalGiliran> daftarSlot,
  ) async {
    _jadwal.removeWhere((j) => j.musimTanamId == musimTanamId);
    final Set<int> seenPetak = <int>{};
    for (final JadwalGiliran slot in daftarSlot) {
      if (!seenPetak.add(slot.petakId)) {
        throw const DuplicateJadwalException();
      }
      _jadwal.add(slot.copyWith(id: _nextId++));
    }
  }

  @override
  Future<int> updateJadwal(JadwalGiliran jadwal) async {
    final int idx = _jadwal.indexWhere((j) => j.id == jadwal.id);
    if (idx >= 0) _jadwal[idx] = jadwal;
    return 1;
  }

  @override
  Future<void> deleteJadwalByMusim(int musimTanamId) async {
    _jadwal.removeWhere((j) => j.musimTanamId == musimTanamId);
  }

  @override
  Future<List<TagihanIuran>> getTagihanByMusim(int musimTanamId) async =>
      _tagihan.where((t) => t.musimTanamId == musimTanamId).toList();

  @override
  Future<int> insertTagihan(TagihanIuran tagihan) async {
    final bool duplikat = _tagihan.any(
      (t) =>
          t.musimTanamId == tagihan.musimTanamId &&
          t.petakId == tagihan.petakId,
    );
    if (duplikat) {
      throw const DuplicateTagihanException();
    }
    final int id = _nextId++;
    _tagihan.add(tagihan.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updateTagihan(TagihanIuran tagihan) async {
    final bool duplikat = _tagihan.any(
      (t) =>
          t.musimTanamId == tagihan.musimTanamId &&
          t.petakId == tagihan.petakId &&
          t.id != tagihan.id,
    );
    if (duplikat) {
      throw const DuplicateTagihanException();
    }
    final int idx = _tagihan.indexWhere((t) => t.id == tagihan.id);
    if (idx >= 0) _tagihan[idx] = tagihan;
    return 1;
  }

  @override
  Future<int> deleteTagihan(int id) async {
    _tagihan.removeWhere((t) => t.id == id);
    return 1;
  }

  @override
  Future<List<PelanggaranAir>> getPelanggaranByMusim(int musimTanamId) async =>
      _pelanggaran.where((p) => p.musimTanamId == musimTanamId).toList();

  @override
  Future<int> insertPelanggaran(PelanggaranAir pelanggaran) async {
    final int existingCount = _pelanggaran
        .where(
          (p) =>
              p.musimTanamId == pelanggaran.musimTanamId &&
              p.petakId == pelanggaran.petakId,
        )
        .length;
    final int nomor = existingCount + 1;
    final int id = _nextId++;
    _pelanggaran.add(
      pelanggaran.copyWith(
        id: id,
        pelanggaranKe: nomor,
        nominalDenda: SubakLogic.hitungDendaPelanggaran(nomor),
      ),
    );
    return id;
  }

  @override
  Future<int> updatePelanggaran(PelanggaranAir pelanggaran) async {
    final int idx = _pelanggaran.indexWhere((p) => p.id == pelanggaran.id);
    if (idx >= 0) _pelanggaran[idx] = pelanggaran;
    return 1;
  }

  @override
  Future<int> deletePelanggaran(int id) async {
    final int idx = _pelanggaran.indexWhere((p) => p.id == id);
    if (idx < 0) return 0;
    final PelanggaranAir target = _pelanggaran.removeAt(idx);
    final List<PelanggaranAir> sisa = _pelanggaran
        .where(
          (p) =>
              p.musimTanamId == target.musimTanamId &&
              p.petakId == target.petakId,
        )
        .toList();
    final List<PelanggaranAir> terurut = SubakLogic.urutkanUlangPelanggaran(
      sisa,
    );
    for (final PelanggaranAir item in terurut) {
      final int i = _pelanggaran.indexWhere((p) => p.id == item.id);
      if (i >= 0) _pelanggaran[i] = item;
    }
    return 1;
  }
}

void main() {
  testWidgets('Menampilkan 4 tab navigasi dan validasi + tambah petak 35 are', (
    WidgetTester tester,
  ) async {
    final InMemorySubakRepository repo = InMemorySubakRepository();
    await tester.pumpWidget(GiliranAirSubakApp(repository: repo));
    await tester.pumpAndSettle();

    // Verifikasi 4 layar utama pada NavigationBar
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Petak'), findsOneWidget);
    expect(find.text('Jadwal'), findsOneWidget);
    expect(find.text('Iuran'), findsOneWidget);

    // Pindah ke tab Petak -> verifikasi empty state
    await tester.tap(find.text('Petak'));
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Petak Sawah'), findsOneWidget);

    // Buka form Tambah Petak
    await tester.tap(find.byKey(const Key('fab_tambah_petak')));
    await tester.pumpAndSettle();

    // Uji validasi form kosong menolak submit
    await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
    await tester.tap(find.byKey(const Key('btn_simpan_petak')));
    await tester.pumpAndSettle();
    expect(find.text('Nama petani wajib diisi'), findsOneWidget);
    expect(find.text('Nama petak sawah wajib diisi'), findsOneWidget);

    // Isi data petak 35 are (iuran proporsional = Rp52.500)
    await tester.enterText(
      find.byKey(const Key('field_nama_petani')),
      'I Wayan Sudarma',
    );
    await tester.enterText(
      find.byKey(const Key('field_nama_petak')),
      'Petak Tengah 1',
    );
    await tester.enterText(
      find.byKey(const Key('field_blok_tempek')),
      'Tempek Tengah',
    );
    await tester.enterText(find.byKey(const Key('field_luas_are')), '35');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
    await tester.tap(find.byKey(const Key('btn_simpan_petak')));
    await tester.pumpAndSettle();

    // Verifikasi petak baru tampil di daftar beserta estimasi iuran Rp52.500
    expect(find.text('Petak Tengah 1'), findsOneWidget);
    expect(find.textContaining('35 are'), findsOneWidget);
    expect(find.textContaining('52.500'), findsOneWidget);
  });

  testWidgets(
    'Form Petak menolak urutan_giliran duplikat dan mengizinkan edit urutan sendiri',
    (WidgetTester tester) async {
      final InMemorySubakRepository repo = InMemorySubakRepository();
      final DateTime now = DateTime(2026, 5, 1);
      await repo.insertPetak(
        PetakSawah(
          namaPetani: 'I Made Adi',
          namaPetak: 'Petak Hulu 1',
          blokTempek: 'Tempek Hulu',
          luasAre: 40,
          urutanGiliran: 1,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(GiliranAirSubakApp(repository: repo));
      await tester.pumpAndSettle();

      // Pindah ke tab Petak
      await tester.tap(find.text('Petak'));
      await tester.pumpAndSettle();
      expect(find.text('Petak Hulu 1'), findsOneWidget);

      // Buka form Tambah Petak -> masukkan urutan duplikat "1"
      await tester.tap(find.byKey(const Key('fab_tambah_petak')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('field_nama_petani')),
        'Ni Luh Sari',
      );
      await tester.enterText(
        find.byKey(const Key('field_nama_petak')),
        'Petak Duplikat',
      );
      await tester.enterText(
        find.byKey(const Key('field_blok_tempek')),
        'Tempek Tengah',
      );
      await tester.enterText(find.byKey(const Key('field_luas_are')), '25');
      await tester.enterText(
        find.byKey(const Key('field_urutan_giliran')),
        '1',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
      await tester.tap(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();

      // Verifikasi ditolak dengan pesan error bahasa Indonesia
      expect(
        find.text('Nomor urut 1 sudah digunakan petak lain'),
        findsOneWidget,
      );
      expect((await repo.getAllPetak()).length, 1);

      // Ubah ke urutan unik "2" -> berhasil tersimpan
      await tester.enterText(
        find.byKey(const Key('field_urutan_giliran')),
        '2',
      );
      await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
      await tester.tap(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();

      expect(find.text('Petak Duplikat'), findsOneWidget);
      expect((await repo.getAllPetak()).length, 2);

      // Tunggu SnackBar selesai agar tidak menutupi tombol di layar edit
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Edit Petak Hulu 1 dengan tetap mempertahankan urutan "1" -> berhasil
      await tester.tap(find.text('Petak Hulu 1'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('field_nama_petak')),
        'Petak Hulu 1 Revisi',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();

      expect(find.text('Petak Hulu 1 Revisi'), findsOneWidget);
    },
  );

  testWidgets(
    'Form Petak menolak nama_petak duplikat (case-insensitive & spasi) tapi boleh nama petani sama',
    (WidgetTester tester) async {
      final InMemorySubakRepository repo = InMemorySubakRepository();
      final DateTime now = DateTime(2026, 5, 1);
      await repo.insertPetak(
        PetakSawah(
          namaPetani: 'I Wayan Sudarma',
          namaPetak: 'Petak A-1',
          blokTempek: 'Tempek Hulu',
          luasAre: 20,
          urutanGiliran: 1,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(GiliranAirSubakApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Petak'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('fab_tambah_petak')));
      await tester.pumpAndSettle();

      // Nama petani SAMA (diizinkan), tetapi nama_petak duplikat beda huruf & spasi (ditolak)
      await tester.enterText(
        find.byKey(const Key('field_nama_petani')),
        'I Wayan Sudarma',
      );
      await tester.enterText(
        find.byKey(const Key('field_nama_petak')),
        '  petak a-1  ',
      );
      await tester.enterText(
        find.byKey(const Key('field_blok_tempek')),
        'Tempek Hulu',
      );
      await tester.enterText(find.byKey(const Key('field_luas_are')), '12,5');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
      await tester.tap(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();

      expect(
        find.text('Nama petak "petak a-1" sudah digunakan petak lain'),
        findsOneWidget,
      );
      expect((await repo.getAllPetak()).length, 1);

      // Ganti ke nama petak unik dengan nama petani yang sama -> berhasil
      await tester.enterText(
        find.byKey(const Key('field_nama_petak')),
        'Petak A-2',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('btn_simpan_petak')));
      await tester.tap(find.byKey(const Key('btn_simpan_petak')));
      await tester.pumpAndSettle();

      expect(find.text('Petak A-2'), findsOneWidget);
      expect((await repo.getAllPetak()).length, 2);
    },
  );

  testWidgets(
    'Dialog Musim Tanam menolak nama musim duplikat (case-insensitive & spasi)',
    (WidgetTester tester) async {
      final InMemorySubakRepository repo = InMemorySubakRepository();
      await repo.insertMusimTanam(
        MusimTanam(
          namaMusim: 'MT I 2026 (Rendeng)',
          tanggalMulai: DateTime(2026, 5, 1),
          isAktif: true,
        ),
      );

      await tester.pumpWidget(GiliranAirSubakApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_kelola_musim')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_tambah_musim_baru')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('field_nama_musim')),
        '  mt i 2026 (rendeng)  ',
      );
      await tester.tap(find.byKey(const Key('btn_simpan_musim')));
      await tester.pumpAndSettle();

      expect(
        find.text('Nama musim tanam "mt i 2026 (rendeng)" sudah ada'),
        findsOneWidget,
      );
      expect((await repo.getAllMusimTanam()).length, 1);
    },
  );

  test('SubakProvider menolak tambah/ubah urutan_giliran duplikat dan mengizinkan self-edit', () async {
    final InMemorySubakRepository repo = InMemorySubakRepository();
    final SubakProvider provider = SubakProvider(repository: repo);
    await provider.loadAllData();

    final DateTime now = DateTime(2026, 5, 1);
    await provider.tambahPetak(
      PetakSawah(
        namaPetani: 'Petani A',
        namaPetak: 'Petak A',
        blokTempek: 'Hulu',
        luasAre: 40,
        urutanGiliran: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await provider.tambahPetak(
      PetakSawah(
        namaPetani: 'Petani B',
        namaPetak: 'Petak B',
        blokTempek: 'Tengah',
        luasAre: 35,
        urutanGiliran: 2,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Tambah petak dengan urutan 1 harus ditolak
    await expectLater(
      () => provider.tambahPetak(
        PetakSawah(
          namaPetani: 'Petani C',
          namaPetak: 'Petak C',
          blokTempek: 'Hilir',
          luasAre: 25,
          urutanGiliran: 1,
          createdAt: now,
          updatedAt: now,
        ),
      ),
      throwsA(isA<DuplicateUrutanException>()),
    );

    // Ubah Petak B (id berbeda) memakai urutan 1 milik Petak A harus ditolak
    final PetakSawah petakB = provider.daftarPetak.firstWhere(
      (p) => p.namaPetak == 'Petak B',
    );
    await expectLater(
      () => provider.ubahPetak(petakB.copyWith(urutanGiliran: 1)),
      throwsA(isA<DuplicateUrutanException>()),
    );

    // Ubah Petak B mempertahankan urutan 2 miliknya sendiri harus diizinkan
    await provider.ubahPetak(petakB.copyWith(namaPetak: 'Petak B Baru'));
    expect(
      provider.daftarPetak.any((p) => p.namaPetak == 'Petak B Baru'),
      isTrue,
    );
  });

  test('SubakProvider: duplikat nama_petak (trim/case), self-edit, duplikat musim & proteksi hapus musim tunggal', () async {
    final InMemorySubakRepository repo = InMemorySubakRepository();
    final SubakProvider provider = SubakProvider(repository: repo);
    await provider.loadAllData();

    final DateTime now = DateTime(2026, 5, 1);
    await provider.tambahPetak(
      PetakSawah(
        namaPetani: 'I Made Budi',
        namaPetak: 'Petak Utara 1',
        blokTempek: 'Hulu',
        luasAre: 35,
        urutanGiliran: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Nama petak duplikat beda huruf besar/kecil & spasi -> ditolak
    await expectLater(
      () => provider.tambahPetak(
        PetakSawah(
          namaPetani: 'I Made Budi',
          namaPetak: '  PETAK utara 1 ',
          blokTempek: 'Hulu',
          luasAre: 20,
          urutanGiliran: 2,
          createdAt: now,
          updatedAt: now,
        ),
      ),
      throwsA(isA<DuplicateNamaPetakException>()),
    );

    // Edit nama petak milik sendiri (tetap sama) -> diizinkan
    final PetakSawah p1 = provider.daftarPetak.first;
    await provider.ubahPetak(p1.copyWith(luasAre: 40));
    expect(provider.daftarPetak.first.luasAre, 40);

    // Duplikat musim tanam (beda huruf/spasi) -> ditolak
    final String namaMusimAwal = provider.musimAktif!.namaMusim;
    await expectLater(
      () => provider.tambahMusimTanam(
        namaMusim: '  ${namaMusimAwal.toLowerCase()}  ',
        tanggalMulai: now,
      ),
      throwsA(isA<DuplicateMusimException>()),
    );

    // Hapus satu-satunya musim tanam -> ditolak
    await expectLater(
      () => provider.hapusMusimTanam(provider.musimAktif!.id!),
      throwsA(isA<MusimAktifException>()),
    );

    // Tambah musim baru lalu hapus musim aktif -> otomatis pindah ke musim lama
    await provider.tambahMusimTanam(
      namaMusim: 'MT II 2026 (Gadu)',
      tanggalMulai: DateTime(2026, 9, 1),
    );
    expect(provider.daftarMusim.length, 2);
    final int idAktifBaru = provider.musimAktif!.id!;
    await provider.hapusMusimTanam(idAktifBaru);
    expect(provider.daftarMusim.length, 1);
    expect(provider.musimAktif?.namaMusim, namaMusimAwal);
  });

  test('SubakProvider: duplikat iuran (satuan & massal), jadwal 0 petak aktif, dan renumber pelanggaran lintas musim', () async {
    final InMemorySubakRepository repo = InMemorySubakRepository();
    final SubakProvider provider = SubakProvider(repository: repo);
    await provider.loadAllData();

    final DateTime now = DateTime(2026, 5, 1);

    // 0 petak aktif -> generateJadwalSiklus aman mengembalikan 0
    expect(await provider.generateJadwalSiklus(now), 0);
    expect(provider.daftarJadwal, isEmpty);

    await provider.tambahPetak(
      PetakSawah(
        namaPetani: 'Petani 1',
        namaPetak: 'Petak 1',
        blokTempek: 'Hulu',
        luasAre: 35,
        urutanGiliran: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await provider.tambahPetak(
      PetakSawah(
        namaPetani: 'Petani 2',
        namaPetak: 'Petak 2',
        blokTempek: 'Hilir',
        luasAre: 20,
        urutanGiliran: 2,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final int petak1Id = provider.daftarPetak[0].id!;
    final int musim1Id = provider.musimAktif!.id!;

    // Tambah tagihan satuan untuk Petak 1
    await provider.tambahTagihan(
      TagihanIuran(
        musimTanamId: musim1Id,
        petakId: petak1Id,
        luasAre: 35,
        nominalIuran: SubakLogic.hitungIuranPokok(35),
        tanggalJatuhTempo: DateTime(2026, 5, 15),
      ),
    );

    // Duplikat tagihan untuk Petak 1 pada musim yang sama -> ditolak
    await expectLater(
      () => provider.tambahTagihan(
        TagihanIuran(
          musimTanamId: musim1Id,
          petakId: petak1Id,
          luasAre: 35,
          nominalIuran: 52500,
          tanggalJatuhTempo: DateTime(2026, 5, 20),
        ),
      ),
      throwsA(isA<DuplicateTagihanException>()),
    );

    // Generate massal -> 1 dibuat (Petak 2), 1 dilewati (Petak 1 sudah ada)
    final ({int dibuat, int dilewati}) hasilMassal = await provider
        .generateTagihanMassal(DateTime(2026, 5, 15));
    expect(hasilMassal.dibuat, 1);
    expect(hasilMassal.dilewati, 1);
    expect(provider.daftarTagihan.length, 2);

    // Catat 3 pelanggaran di Musim 1 (50rb, 100rb, 200rb) lalu hapus pelanggaran ke-2
    await provider.catatPelanggaran(
      petakId: petak1Id,
      jenisPelanggaran: 'Pelanggaran 1',
      tanggalPelanggaran: DateTime(2026, 5, 2),
    );
    await provider.catatPelanggaran(
      petakId: petak1Id,
      jenisPelanggaran: 'Pelanggaran 2',
      tanggalPelanggaran: DateTime(2026, 5, 4),
    );
    await provider.catatPelanggaran(
      petakId: petak1Id,
      jenisPelanggaran: 'Pelanggaran 3',
      tanggalPelanggaran: DateTime(2026, 5, 6),
    );
    expect(provider.totalDendaMusim, 350000);

    final PelanggaranAir keDua = provider.daftarPelanggaran.firstWhere(
      (p) => p.pelanggaranKe == 2,
    );
    await provider.hapusPelanggaran(keDua.id!);

    // Sisa 2 pelanggaran harus otomatis menjadi ke-1 (50rb) dan ke-2 (100rb)
    final List<int> nomorSisa =
        provider.daftarPelanggaran.map((p) => p.pelanggaranKe).toList()..sort();
    expect(nomorSisa, [1, 2]);
    expect(provider.totalDendaMusim, 150000);

    // Generate jadwal di Musim 1 dengan kode khusus
    expect(
      await provider.generateJadwalSiklus(now, kodeSiklus: 'SIKLUS-UNIK-1'),
      2,
    );

    // Ganti ke Musim 2 -> tagihan, jadwal, pelanggaran Musim 1 terisolasi (kosong di Musim 2)
    await provider.tambahMusimTanam(
      namaMusim: 'MT II 2026 (Gadu)',
      tanggalMulai: DateTime(2026, 9, 1),
    );
    expect(provider.daftarTagihan, isEmpty);
    expect(provider.daftarJadwal, isEmpty);
    expect(provider.daftarPelanggaran, isEmpty);
    expect(provider.hitungPelanggaranBerikutnya(petak1Id), 1);

    // Kode siklus yang sudah dipakai di Musim 1 ditolak di Musim 2
    await expectLater(
      () => provider.generateJadwalSiklus(now, kodeSiklus: 'siklus-unik-1'),
      throwsA(isA<DuplicateJadwalException>()),
    );
  });
}
