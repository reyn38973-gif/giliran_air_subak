import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';

/// Exception dasar untuk pelanggaran aturan keunikan data di aplikasi Subak.
class DuplicateDataException implements Exception {
  const DuplicateDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Exception khusus ketika nomor urut giliran (`urutan_giliran`) sudah dipakai
/// oleh petak sawah lain.
class DuplicateUrutanException extends DuplicateDataException {
  const DuplicateUrutanException(this.urutanGiliran)
    : super('Nomor urut $urutanGiliran sudah digunakan petak lain');

  final int urutanGiliran;
}

/// Exception khusus ketika nama/kode petak (`nama_petak`) sudah dipakai.
class DuplicateNamaPetakException extends DuplicateDataException {
  const DuplicateNamaPetakException(this.namaPetak)
    : super('Nama petak "$namaPetak" sudah digunakan petak lain');

  final String namaPetak;
}

/// Exception khusus ketika nama musim tanam sudah ada.
class DuplicateMusimException extends DuplicateDataException {
  const DuplicateMusimException(this.namaMusim)
    : super('Nama musim tanam "$namaMusim" sudah ada');

  final String namaMusim;
}

/// Exception khusus ketika tagihan iuran untuk petak dan musim yang sama sudah ada.
class DuplicateTagihanException extends DuplicateDataException {
  const DuplicateTagihanException([
    super.message =
        'Tagihan iuran untuk petak ini pada musim tanam aktif sudah ada',
  ]);
}

/// Exception khusus ketika kode siklus atau slot petak duplikat dalam jadwal.
class DuplicateJadwalException extends DuplicateDataException {
  const DuplicateJadwalException([
    super.message = 'Kode siklus atau slot petak sudah ada dalam jadwal',
  ]);
}

/// Exception ketika operasi pada musim tanam melanggar aturan integritas
/// (misalnya mencoba menghapus satu-satunya musim tanam yang tersedia).
class MusimAktifException implements Exception {
  const MusimAktifException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak penyimpanan data agar [SubakProvider] terpisah dari implementasi
/// SQLite langsung (memudahkan pengujian widget tanpa plugin native).
abstract class SubakRepository {
  // === Musim Tanam ===
  Future<List<MusimTanam>> getAllMusimTanam();
  Future<int> insertMusimTanam(MusimTanam musim);
  Future<void> setMusimAktif(int musimId);
  Future<int> deleteMusimTanam(int id);

  // === Petak Sawah ===
  Future<List<PetakSawah>> getAllPetak();
  Future<int> insertPetak(PetakSawah petak);
  Future<int> updatePetak(PetakSawah petak);
  Future<int> deletePetak(int id);

  // === Jadwal Giliran ===
  Future<List<JadwalGiliran>> getJadwalByMusim(int musimTanamId);
  Future<bool> isKodeSiklusDipakaiMusimLain(
    String kodeSiklus, {
    required int musimTanamId,
  });
  Future<void> replaceJadwalMusim(
    int musimTanamId,
    List<JadwalGiliran> daftarSlot,
  );
  Future<int> updateJadwal(JadwalGiliran jadwal);
  Future<void> deleteJadwalByMusim(int musimTanamId);

  // === Tagihan Iuran ===
  Future<List<TagihanIuran>> getTagihanByMusim(int musimTanamId);
  Future<int> insertTagihan(TagihanIuran tagihan);
  Future<int> updateTagihan(TagihanIuran tagihan);
  Future<int> deleteTagihan(int id);

  // === Pelanggaran Air ===
  Future<List<PelanggaranAir>> getPelanggaranByMusim(int musimTanamId);
  Future<int> insertPelanggaran(PelanggaranAir pelanggaran);
  Future<int> updatePelanggaran(PelanggaranAir pelanggaran);
  Future<int> deletePelanggaran(int id);
}
