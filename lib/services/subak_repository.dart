import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';

/// Exception khusus ketika nomor urut giliran (`urutan_giliran`) sudah dipakai
/// oleh petak sawah lain.
class DuplicateUrutanException implements Exception {
  const DuplicateUrutanException(this.urutanGiliran);

  final int urutanGiliran;

  String get message => 'Nomor urut $urutanGiliran sudah digunakan petak lain';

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
