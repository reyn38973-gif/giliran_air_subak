import 'package:flutter/foundation.dart';

import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import '../services/database_helper.dart';
import '../services/subak_logic.dart';
import '../services/subak_repository.dart';

class SubakProvider extends ChangeNotifier {
  SubakProvider({SubakRepository? repository})
    : _repository = repository ?? DatabaseHelper.instance;

  final SubakRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;

  List<MusimTanam> _daftarMusim = [];
  MusimTanam? _musimAktif;
  List<PetakSawah> _daftarPetak = [];
  List<JadwalGiliran> _daftarJadwal = [];
  List<TagihanIuran> _daftarTagihan = [];
  List<PelanggaranAir> _daftarPelanggaran = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<MusimTanam> get daftarMusim => List.unmodifiable(_daftarMusim);
  MusimTanam? get musimAktif => _musimAktif;
  List<PetakSawah> get daftarPetak => List.unmodifiable(_daftarPetak);
  List<PetakSawah> get petakAktif =>
      _daftarPetak.where((p) => p.isAktif).toList(growable: false);
  List<JadwalGiliran> get daftarJadwal => List.unmodifiable(_daftarJadwal);
  List<TagihanIuran> get daftarTagihan => List.unmodifiable(_daftarTagihan);
  List<PelanggaranAir> get daftarPelanggaran =>
      List.unmodifiable(_daftarPelanggaran);

  double get totalLuasAktif =>
      petakAktif.fold<double>(0, (sum, item) => sum + item.luasAre);

  int get totalIuranMusim =>
      _daftarTagihan.fold<int>(0, (sum, item) => sum + item.nominalIuran);

  int get totalIuranLunas => _daftarTagihan
      .where((t) => t.statusBayar == StatusBayar.lunas)
      .fold<int>(0, (sum, item) => sum + item.nominalIuran);

  int get totalIuranBelumLunas => _daftarTagihan
      .where((t) => t.statusBayar == StatusBayar.belumLunas)
      .fold<int>(0, (sum, item) => sum + item.nominalIuran);

  int get totalDendaMusim =>
      _daftarPelanggaran.fold<int>(0, (sum, item) => sum + item.nominalDenda);

  int get totalDendaBelumLunas => _daftarPelanggaran
      .where((p) => p.statusBayar == StatusBayar.belumLunas)
      .fold<int>(0, (sum, item) => sum + item.nominalDenda);

  PetakSawah? cariPetakById(int petakId) {
    for (final PetakSawah petak in _daftarPetak) {
      if (petak.id == petakId) return petak;
    }
    return null;
  }

  int estimasiDurasiPetak(PetakSawah petak) {
    if (!petak.isAktif || totalLuasAktif <= 0 || petak.luasAre <= 0) return 0;
    return SubakLogic.hitungDurasiMenit(
      luasAre: petak.luasAre,
      totalLuasAre: totalLuasAktif,
    );
  }

  int hitungPelanggaranBerikutnya(int petakId) {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return 1;
    return SubakLogic.hitungNomorPelanggaranBerikutnya(
      riwayatPelanggaran: _daftarPelanggaran,
      petakId: petakId,
      musimTanamId: musimId,
    );
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _daftarMusim = await _repository.getAllMusimTanam();
      if (_daftarMusim.isEmpty) {
        final DateTime now = DateTime.now();
        final int newId = await _repository.insertMusimTanam(
          MusimTanam(
            namaMusim: 'MT I ${now.year} (Rendeng)',
            tanggalMulai: DateTime(now.year, now.month, 1),
            isAktif: true,
            catatan: 'Musim tanam awal',
          ),
        );
        _daftarMusim = await _repository.getAllMusimTanam();
        _musimAktif = _daftarMusim.firstWhere(
          (m) => m.id == newId,
          orElse: () => _daftarMusim.first,
        );
      } else {
        _musimAktif = _daftarMusim.firstWhere(
          (m) => m.isAktif,
          orElse: () => _daftarMusim.first,
        );
      }

      _daftarPetak = await _repository.getAllPetak();

      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarJadwal = await _repository.getJadwalByMusim(musimId);
        _daftarTagihan = await _repository.getTagihanByMusim(musimId);
        _daftarPelanggaran = await _repository.getPelanggaranByMusim(musimId);
      } else {
        _daftarJadwal = [];
        _daftarTagihan = [];
        _daftarPelanggaran = [];
      }
    } catch (e) {
      _errorMessage = 'Gagal memuat data subak: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== MUSIM TANAM ====================

  Future<void> tambahMusimTanam({
    required String namaMusim,
    required DateTime tanggalMulai,
    String? catatan,
    bool aktifkanLangsung = true,
  }) async {
    try {
      _errorMessage = null;
      await _repository.insertMusimTanam(
        MusimTanam(
          namaMusim: namaMusim.trim(),
          tanggalMulai: tanggalMulai,
          isAktif: aktifkanLangsung,
          catatan: catatan?.trim().isEmpty == true ? null : catatan?.trim(),
        ),
      );
      await loadAllData();
    } catch (e) {
      _errorMessage = 'Gagal menambah musim tanam: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> pilihMusimAktif(int musimId) async {
    try {
      _errorMessage = null;
      await _repository.setMusimAktif(musimId);
      await loadAllData();
    } catch (e) {
      _errorMessage = 'Gagal mengganti musim tanam: $e';
      notifyListeners();
      rethrow;
    }
  }

  // ==================== PETAK SAWAH ====================

  /// Mengecek apakah [urutan] sudah dipakai petak lain.
  /// Saat mode edit, isi [abaikanPetakId] dengan ID petak yang sedang diedit.
  bool isUrutanGiliranDipakai(int urutan, {int? abaikanPetakId}) {
    return _daftarPetak.any(
      (PetakSawah p) =>
          p.urutanGiliran == urutan &&
          (abaikanPetakId == null || p.id != abaikanPetakId),
    );
  }

  /// Menghasilkan saran nomor urut berikutnya yang belum dipakai.
  int saranUrutanGiliranBerikutnya() {
    if (_daftarPetak.isEmpty) return 1;
    int maxUrutan = 0;
    for (final PetakSawah p in _daftarPetak) {
      if (p.urutanGiliran > maxUrutan) {
        maxUrutan = p.urutanGiliran;
      }
    }
    return maxUrutan + 1;
  }

  Future<void> tambahPetak(PetakSawah petak) async {
    if (isUrutanGiliranDipakai(petak.urutanGiliran)) {
      throw DuplicateUrutanException(petak.urutanGiliran);
    }
    try {
      _errorMessage = null;
      await _repository.insertPetak(petak);
      await loadAllData();
    } on DuplicateUrutanException {
      rethrow;
    } catch (e) {
      _errorMessage = 'Gagal menambah petak sawah: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> ubahPetak(PetakSawah petak) async {
    if (isUrutanGiliranDipakai(petak.urutanGiliran, abaikanPetakId: petak.id)) {
      throw DuplicateUrutanException(petak.urutanGiliran);
    }
    try {
      _errorMessage = null;
      await _repository.updatePetak(petak);
      await loadAllData();
    } on DuplicateUrutanException {
      rethrow;
    } catch (e) {
      _errorMessage = 'Gagal mengubah petak sawah: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> hapusPetak(int id) async {
    try {
      _errorMessage = null;
      await _repository.deletePetak(id);
      await loadAllData();
    } catch (e) {
      _errorMessage = 'Gagal menghapus petak sawah: $e';
      notifyListeners();
      rethrow;
    }
  }

  // ==================== JADWAL GILIRAN ====================

  Future<int> generateJadwalSiklus(DateTime waktuMulai) async {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return 0;

    final List<JadwalGiliran> daftarSlot = SubakLogic.buatJadwalSiklus(
      daftarPetak: _daftarPetak,
      musimTanamId: musimId,
      waktuMulai: waktuMulai,
    );

    if (daftarSlot.isEmpty) return 0;

    try {
      _errorMessage = null;
      await _repository.replaceJadwalMusim(musimId, daftarSlot);
      _daftarJadwal = await _repository.getJadwalByMusim(musimId);
      notifyListeners();
      return _daftarJadwal.length;
    } catch (e) {
      _errorMessage = 'Gagal membuat jadwal siklus: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> ubahStatusJadwal(
    JadwalGiliran jadwal,
    StatusGiliran statusBaru, {
    String? catatan,
  }) async {
    try {
      _errorMessage = null;
      final JadwalGiliran updated = jadwal.copyWith(
        status: statusBaru,
        catatan: catatan ?? jadwal.catatan,
      );
      await _repository.updateJadwal(updated);
      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarJadwal = await _repository.getJadwalByMusim(musimId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal memperbarui status jadwal: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> resetJadwalMusimAktif() async {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return;
    try {
      _errorMessage = null;
      await _repository.deleteJadwalByMusim(musimId);
      _daftarJadwal = [];
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal menghapus jadwal: $e';
      notifyListeners();
      rethrow;
    }
  }

  // ==================== TAGIHAN IURAN ====================

  Future<int> generateTagihanMassal(DateTime tanggalJatuhTempo) async {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return 0;

    final Set<int> petakSudahDitagih = _daftarTagihan
        .map((t) => t.petakId)
        .toSet();

    int jumlahBaru = 0;
    try {
      _errorMessage = null;
      for (final PetakSawah petak in petakAktif) {
        if (petak.id == null || petakSudahDitagih.contains(petak.id)) continue;
        final int nominal = SubakLogic.hitungIuranPokok(petak.luasAre);
        await _repository.insertTagihan(
          TagihanIuran(
            musimTanamId: musimId,
            petakId: petak.id!,
            luasAre: petak.luasAre,
            nominalIuran: nominal,
            tanggalJatuhTempo: tanggalJatuhTempo,
          ),
        );
        jumlahBaru++;
      }
      _daftarTagihan = await _repository.getTagihanByMusim(musimId);
      notifyListeners();
      return jumlahBaru;
    } catch (e) {
      _errorMessage = 'Gagal membuat tagihan massal: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> tambahTagihan(TagihanIuran tagihan) async {
    try {
      _errorMessage = null;
      await _repository.insertTagihan(tagihan);
      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarTagihan = await _repository.getTagihanByMusim(musimId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal menambah tagihan: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> ubahTagihan(TagihanIuran tagihan) async {
    try {
      _errorMessage = null;
      await _repository.updateTagihan(tagihan);
      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarTagihan = await _repository.getTagihanByMusim(musimId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal mengubah tagihan: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleLunasTagihan(TagihanIuran tagihan) async {
    final bool jadiLunas = tagihan.statusBayar != StatusBayar.lunas;
    await ubahTagihan(
      tagihan.copyWith(
        statusBayar: jadiLunas ? StatusBayar.lunas : StatusBayar.belumLunas,
        tanggalBayar: jadiLunas ? DateTime.now() : null,
        clearTanggalBayar: !jadiLunas,
      ),
    );
  }

  Future<void> hapusTagihan(int id) async {
    try {
      _errorMessage = null;
      await _repository.deleteTagihan(id);
      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarTagihan = await _repository.getTagihanByMusim(musimId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal menghapus tagihan: $e';
      notifyListeners();
      rethrow;
    }
  }

  // ==================== PELANGGARAN AIR ====================

  Future<void> catatPelanggaran({
    required int petakId,
    required String jenisPelanggaran,
    required DateTime tanggalPelanggaran,
    String? catatan,
  }) async {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return;

    final int pelanggaranKe = hitungPelanggaranBerikutnya(petakId);
    final int nominalDenda = SubakLogic.hitungDendaPelanggaran(pelanggaranKe);

    try {
      _errorMessage = null;
      await _repository.insertPelanggaran(
        PelanggaranAir(
          musimTanamId: musimId,
          petakId: petakId,
          pelanggaranKe: pelanggaranKe,
          nominalDenda: nominalDenda,
          jenisPelanggaran: jenisPelanggaran.trim(),
          tanggalPelanggaran: tanggalPelanggaran,
          catatan: catatan?.trim().isEmpty == true ? null : catatan?.trim(),
        ),
      );
      _daftarPelanggaran = await _repository.getPelanggaranByMusim(musimId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal mencatat pelanggaran: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleLunasPelanggaran(PelanggaranAir pelanggaran) async {
    final bool jadiLunas = pelanggaran.statusBayar != StatusBayar.lunas;
    try {
      _errorMessage = null;
      await _repository.updatePelanggaran(
        pelanggaran.copyWith(
          statusBayar: jadiLunas ? StatusBayar.lunas : StatusBayar.belumLunas,
        ),
      );
      final int? musimId = _musimAktif?.id;
      if (musimId != null) {
        _daftarPelanggaran = await _repository.getPelanggaranByMusim(musimId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal memperbarui status denda: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> hapusPelanggaran(int id) async {
    final int? musimId = _musimAktif?.id;
    if (musimId == null) return;

    try {
      _errorMessage = null;
      await _repository.deletePelanggaran(id);
      _daftarPelanggaran = await _repository.getPelanggaranByMusim(musimId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal menghapus pelanggaran: $e';
      notifyListeners();
      rethrow;
    }
  }
}
