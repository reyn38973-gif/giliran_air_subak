import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giliran_air_subak/main.dart';
import 'package:giliran_air_subak/models/jadwal_giliran.dart';
import 'package:giliran_air_subak/models/musim_tanam.dart';
import 'package:giliran_air_subak/models/pelanggaran_air.dart';
import 'package:giliran_air_subak/models/petak_sawah.dart';
import 'package:giliran_air_subak/models/tagihan_iuran.dart';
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
    if (musim.isAktif) {
      for (int i = 0; i < _musim.length; i++) {
        _musim[i] = _musim[i].copyWith(isAktif: false);
      }
    }
    final int id = _nextId++;
    _musim.add(musim.copyWith(id: id));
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
    _musim.removeWhere((m) => m.id == id);
    return 1;
  }

  @override
  Future<List<PetakSawah>> getAllPetak() async => List.from(_petak);

  @override
  Future<int> insertPetak(PetakSawah petak) async {
    final int id = _nextId++;
    _petak.add(petak.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updatePetak(PetakSawah petak) async {
    final int idx = _petak.indexWhere((p) => p.id == petak.id);
    if (idx >= 0) _petak[idx] = petak;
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
  Future<void> replaceJadwalMusim(
    int musimTanamId,
    List<JadwalGiliran> daftarSlot,
  ) async {
    _jadwal.removeWhere((j) => j.musimTanamId == musimTanamId);
    for (final JadwalGiliran slot in daftarSlot) {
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
    final int id = _nextId++;
    _tagihan.add(tagihan.copyWith(id: id));
    return id;
  }

  @override
  Future<int> updateTagihan(TagihanIuran tagihan) async {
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
    final int id = _nextId++;
    _pelanggaran.add(pelanggaran.copyWith(id: id));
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
    _pelanggaran.removeWhere((p) => p.id == id);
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
}
