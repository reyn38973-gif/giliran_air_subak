import 'package:flutter_test/flutter_test.dart';
import 'package:giliran_air_subak/models/jadwal_giliran.dart';
import 'package:giliran_air_subak/models/pelanggaran_air.dart';
import 'package:giliran_air_subak/models/petak_sawah.dart';
import 'package:giliran_air_subak/services/subak_logic.dart';

PetakSawah _buatPetak({
  required int id,
  required String nama,
  required double luasAre,
  required int urutan,
  bool isAktif = true,
}) {
  final DateTime now = DateTime(2026, 5, 1);
  return PetakSawah(
    id: id,
    namaPetani: 'Petani $nama',
    namaPetak: nama,
    blokTempek: 'Tempek Hulu',
    luasAre: luasAre,
    urutanGiliran: urutan,
    isAktif: isAktif,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('SubakLogic — Siklus 72 Jam & Pembulatan 15 Menit', () {
    test('Contoh wajib PDF: 40 / 35 / 25 are -> 28j 45m, 25j 15m, 18j', () {
      final List<PetakSawah> daftarPetak = [
        _buatPetak(id: 1, nama: 'Petak A', luasAre: 40, urutan: 1),
        _buatPetak(id: 2, nama: 'Petak B', luasAre: 35, urutan: 2),
        _buatPetak(id: 3, nama: 'Petak C', luasAre: 25, urutan: 3),
      ];
      final DateTime mulai = DateTime(2026, 5, 1, 6, 0);

      final List<JadwalGiliran> jadwal = SubakLogic.buatJadwalSiklus(
        daftarPetak: daftarPetak,
        musimTanamId: 1,
        waktuMulai: mulai,
      );

      expect(jadwal.length, 3);
      expect(jadwal[0].durasiMenit, 1725); // 28 jam 45 menit
      expect(jadwal[1].durasiMenit, 1515); // 25 jam 15 menit
      expect(jadwal[2].durasiMenit, 1080); // 18 jam 0 menit

      expect(SubakLogic.formatDurasi(jadwal[0].durasiMenit), '28j 45m');
      expect(SubakLogic.formatDurasi(jadwal[1].durasiMenit), '25j 15m');
      expect(SubakLogic.formatDurasi(jadwal[2].durasiMenit), '18j');

      final int totalMenit = jadwal.fold<int>(
        0,
        (sum, item) => sum + item.durasiMenit,
      );
      expect(totalMenit, 4320); // tepat 72 jam
      expect(jadwal.last.waktuSelesai, mulai.add(const Duration(hours: 72)));
    });

    test('Penyesuaian sisa pembulatan 15 menit menjaga total tepat 72 jam', () {
      final List<PetakSawah> daftarPetak = [
        _buatPetak(id: 1, nama: 'Petak A', luasAre: 10, urutan: 1),
        _buatPetak(id: 2, nama: 'Petak B', luasAre: 10, urutan: 2),
        _buatPetak(id: 3, nama: 'Petak C', luasAre: 15, urutan: 3),
      ];

      final List<JadwalGiliran> jadwal = SubakLogic.buatJadwalSiklus(
        daftarPetak: daftarPetak,
        musimTanamId: 1,
        waktuMulai: DateTime(2026, 5, 1, 6, 0),
      );

      expect(jadwal[0].durasiMenit, 1230);
      expect(jadwal[1].durasiMenit, 1230);
      expect(jadwal[2].durasiMenit, 1860);
      for (final JadwalGiliran slot in jadwal) {
        expect(slot.durasiMenit % SubakLogic.intervalPembulatanMenit, 0);
      }
      final int totalMenit = jadwal.fold<int>(
        0,
        (sum, item) => sum + item.durasiMenit,
      );
      expect(totalMenit, SubakLogic.durasiSiklusMenit);
    });

    test('Batas minimal durasi tetap 15 menit untuk petak sangat kecil', () {
      final int durasi = SubakLogic.hitungDurasiMenit(
        luasAre: 1,
        totalLuasAre: 1000,
      );
      expect(durasi, SubakLogic.minimalDurasiMenit);
    });

    test('Mengurutkan hulu ke hilir dan mengecualikan petak nonaktif', () {
      final List<PetakSawah> daftarPetak = [
        _buatPetak(id: 10, nama: 'Hilir', luasAre: 20, urutan: 3),
        _buatPetak(
          id: 11,
          nama: 'Bero',
          luasAre: 50,
          urutan: 2,
          isAktif: false,
        ),
        _buatPetak(id: 12, nama: 'Hulu', luasAre: 20, urutan: 1),
      ];

      final List<JadwalGiliran> jadwal = SubakLogic.buatJadwalSiklus(
        daftarPetak: daftarPetak,
        musimTanamId: 1,
        waktuMulai: DateTime(2026, 5, 1, 6, 0),
      );

      expect(jadwal.length, 2);
      expect(jadwal[0].petakId, 12);
      expect(jadwal[1].petakId, 10);
      expect(jadwal[0].durasiMenit, 2160);
      expect(jadwal[1].durasiMenit, 2160);
    });
  });

  group('SubakLogic — Iuran Air Proporsional (Rp15.000 per 10 are)', () {
    test('Contoh wajib PDF: 35 are -> Rp52.500', () {
      expect(SubakLogic.hitungIuranPokok(35), 52500);
      expect(SubakLogic.hitungIuranPokok(10), 15000);
      expect(SubakLogic.hitungIuranPokok(25), 37500);
      expect(SubakLogic.hitungIuranPokok(40), 60000);
    });
  });

  group('SubakLogic — Denda Progresif 2x & Reset Musim Tanam', () {
    test('Contoh wajib PDF: ke-1 Rp50.000, ke-2 Rp100.000, ke-3 Rp200.000', () {
      expect(SubakLogic.hitungDendaPelanggaran(0), 0);
      expect(SubakLogic.hitungDendaPelanggaran(1), 50000);
      expect(SubakLogic.hitungDendaPelanggaran(2), 100000);
      expect(SubakLogic.hitungDendaPelanggaran(3), 200000);
      expect(SubakLogic.hitungDendaPelanggaran(4), 400000);
    });

    test('Hitungan pelanggaran otomatis reset ke-1 saat ganti Musim Tanam', () {
      final List<PelanggaranAir> riwayat = [
        PelanggaranAir(
          id: 1,
          musimTanamId: 1,
          petakId: 7,
          pelanggaranKe: 1,
          nominalDenda: 50000,
          jenisPelanggaran: 'Pelanggaran 1',
          tanggalPelanggaran: DateTime(2026, 5, 2),
        ),
        PelanggaranAir(
          id: 2,
          musimTanamId: 1,
          petakId: 7,
          pelanggaranKe: 2,
          nominalDenda: 100000,
          jenisPelanggaran: 'Pelanggaran 2',
          tanggalPelanggaran: DateTime(2026, 5, 5),
        ),
        PelanggaranAir(
          id: 3,
          musimTanamId: 1,
          petakId: 7,
          pelanggaranKe: 3,
          nominalDenda: 200000,
          jenisPelanggaran: 'Pelanggaran 3',
          tanggalPelanggaran: DateTime(2026, 5, 9),
        ),
      ];

      // Di musim yang sama (musimId = 1), pelanggaran berikutnya adalah ke-4.
      final int diMusimSama = SubakLogic.hitungNomorPelanggaranBerikutnya(
        riwayatPelanggaran: riwayat,
        petakId: 7,
        musimTanamId: 1,
      );
      expect(diMusimSama, 4);
      expect(SubakLogic.hitungDendaPelanggaran(diMusimSama), 400000);

      // Di musim tanam baru (musimId = 2), hitungan reset kembali ke-1 (Rp50.000).
      final int diMusimBaru = SubakLogic.hitungNomorPelanggaranBerikutnya(
        riwayatPelanggaran: riwayat,
        petakId: 7,
        musimTanamId: 2,
      );
      expect(diMusimBaru, 1);
      expect(SubakLogic.hitungDendaPelanggaran(diMusimBaru), 50000);
    });
  });

  group('SubakLogic — Validasi Input Tidak Valid', () {
    test('Melempar ArgumentError untuk luas/pelanggaran tidak valid', () {
      expect(
        () => SubakLogic.hitungDurasiMenit(luasAre: 0, totalLuasAre: 100),
        throwsArgumentError,
      );
      expect(
        () => SubakLogic.hitungDurasiMenit(luasAre: 10, totalLuasAre: -5),
        throwsArgumentError,
      );
      expect(() => SubakLogic.hitungIuranPokok(0), throwsArgumentError);
      expect(() => SubakLogic.hitungDendaPelanggaran(-1), throwsArgumentError);
      expect(
        SubakLogic.buatJadwalSiklus(
          daftarPetak: const [],
          musimTanamId: 1,
          waktuMulai: DateTime(2026, 5, 1),
        ),
        isEmpty,
      );
    });
  });
}
