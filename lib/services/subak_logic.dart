import 'dart:math';

import '../models/jadwal_giliran.dart';
import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';

/// Kelas logika bisnis Dart murni untuk aplikasi Giliran Air Subak.
/// Seluruh konstanta dipusatkan di sini agar mudah diubah saat demo live-edit.
class SubakLogic {
  // === KONSTANTA ATURAN BISNIS (SIAP LIVE-EDIT) ===
  static const int durasiSiklusJam = 72;
  static const int durasiSiklusMenit = durasiSiklusJam * 60; // 4.320 menit
  static const int intervalPembulatanMenit = 15;
  static const int minimalDurasiMenit = 15;

  static const double satuanLuasIuranAre = 10.0;
  static const int tarifIuranPerSatuan = 15000; // Rp15.000 per 10 are

  static const int dendaDasarPelanggaran = 50000; // Pelanggaran ke-1 = Rp50.000
  static const int pengaliDendaPelanggaran = 2; // 2x lipat per pelanggaran

  /// Menghitung jatah durasi air (menit) untuk satu petak sawah secara
  /// proporsional dalam 1 siklus (72 jam) dengan pembulatan kelipatan 15 menit.
  static int hitungDurasiMenit({
    required double luasAre,
    required double totalLuasAre,
  }) {
    if (luasAre <= 0) {
      throw ArgumentError.value(luasAre, 'luasAre', 'Luas petak harus > 0');
    }
    if (totalLuasAre <= 0) {
      throw ArgumentError.value(
        totalLuasAre,
        'totalLuasAre',
        'Total luas harus > 0',
      );
    }

    final double menitMentah = (luasAre / totalLuasAre) * durasiSiklusMenit;
    final int menitBulat =
        (menitMentah / intervalPembulatanMenit).round() *
        intervalPembulatanMenit;

    return max(minimalDurasiMenit, menitBulat);
  }

  /// Menyusun jadwal giliran air satu siklus penuh (72 jam) untuk seluruh petak
  /// aktif yang diurutkan dari hulu ke hilir ([PetakSawah.urutanGiliran]).
  static List<JadwalGiliran> buatJadwalSiklus({
    required List<PetakSawah> daftarPetak,
    required int musimTanamId,
    required DateTime waktuMulai,
    String? kodeSiklus,
  }) {
    final List<PetakSawah> petakAktif =
        daftarPetak.where((p) => p.isAktif && p.luasAre > 0).toList()
          ..sort((a, b) {
            final int cmpUrutan = a.urutanGiliran.compareTo(b.urutanGiliran);
            if (cmpUrutan != 0) return cmpUrutan;
            return (a.id ?? 0).compareTo(b.id ?? 0);
          });

    if (petakAktif.isEmpty) {
      return const [];
    }

    final double totalLuas = petakAktif.fold<double>(
      0,
      (sum, item) => sum + item.luasAre,
    );

    final List<int> durasiList = petakAktif
        .map(
          (petak) => hitungDurasiMenit(
            luasAre: petak.luasAre,
            totalLuasAre: totalLuas,
          ),
        )
        .toList();

    // Penyesuaian selisih pembulatan agar total satu siklus tetap tepat 72 jam.
    final int totalDurasi = durasiList.fold<int>(0, (sum, d) => sum + d);
    final int selisih = durasiSiklusMenit - totalDurasi;

    if (selisih != 0) {
      final int idxTerakhir = durasiList.length - 1;
      if (durasiList[idxTerakhir] + selisih >= minimalDurasiMenit) {
        durasiList[idxTerakhir] += selisih;
      } else {
        int idxTerbesar = 0;
        for (int i = 1; i < durasiList.length; i++) {
          if (durasiList[i] > durasiList[idxTerbesar]) {
            idxTerbesar = i;
          }
        }
        if (durasiList[idxTerbesar] + selisih >= minimalDurasiMenit) {
          durasiList[idxTerbesar] += selisih;
        }
      }
    }

    final String kode = kodeSiklus ?? _buatKodeSiklus(waktuMulai);
    DateTime cursor = waktuMulai;
    final List<JadwalGiliran> hasil = [];

    for (int i = 0; i < petakAktif.length; i++) {
      final PetakSawah petak = petakAktif[i];
      final int durasi = durasiList[i];
      final DateTime selesai = cursor.add(Duration(minutes: durasi));

      hasil.add(
        JadwalGiliran(
          musimTanamId: musimTanamId,
          kodeSiklus: kode,
          petakId: petak.id ?? 0,
          urutanSlot: i + 1,
          luasSaatJadwal: petak.luasAre,
          durasiMenit: durasi,
          waktuMulai: cursor,
          waktuSelesai: selesai,
        ),
      );
      cursor = selesai;
    }

    return hasil;
  }

  /// Menghitung iuran air proporsional (Rp15.000 per 10 are).
  /// Contoh: 35 are -> (35 / 10) * 15.000 = Rp52.500.
  static int hitungIuranPokok(double luasAre) {
    if (luasAre <= 0) {
      throw ArgumentError.value(luasAre, 'luasAre', 'Luas petak harus > 0');
    }
    return ((luasAre / satuanLuasIuranAre) * tarifIuranPerSatuan).round();
  }

  /// Menghitung denda pelanggaran progresif dalam musim tanam yang sama.
  /// Ke-1 = Rp50.000, lalu 2x lipat tiap pelanggaran berikutnya (ke-3 = Rp200.000).
  static int hitungDendaPelanggaran(int pelanggaranKe) {
    if (pelanggaranKe < 0) {
      throw ArgumentError.value(
        pelanggaranKe,
        'pelanggaranKe',
        'Nomor pelanggaran tidak boleh negatif',
      );
    }
    if (pelanggaranKe == 0) return 0;

    return dendaDasarPelanggaran *
        pow(pengaliDendaPelanggaran, pelanggaranKe - 1).toInt();
  }

  /// Menentukan nomor pelanggaran berikutnya untuk suatu petak pada musim tanam
  /// tertentu. Otomatis kembali ke 1 (reset) saat berganti musim tanam.
  static int hitungNomorPelanggaranBerikutnya({
    required List<PelanggaranAir> riwayatPelanggaran,
    required int petakId,
    required int musimTanamId,
  }) {
    final int jumlahSebelumnya = riwayatPelanggaran
        .where(
          (item) =>
              item.petakId == petakId && item.musimTanamId == musimTanamId,
        )
        .length;
    return jumlahSebelumnya + 1;
  }

  /// Memformat durasi menit ke bentuk ringkas Indonesia (mis. "28j 45m", "18j").
  static String formatDurasi(int totalMenit) {
    if (totalMenit < 0) {
      throw ArgumentError.value(
        totalMenit,
        'totalMenit',
        'Durasi tidak boleh negatif',
      );
    }
    final int jam = totalMenit ~/ 60;
    final int menit = totalMenit % 60;
    if (jam == 0) return '${menit}m';
    if (menit == 0) return '${jam}j';
    return '${jam}j ${menit}m';
  }

  static String _buatKodeSiklus(DateTime waktu) {
    String duaDigit(int n) => n.toString().padLeft(2, '0');
    return 'SIKLUS-${waktu.year}${duaDigit(waktu.month)}${duaDigit(waktu.day)}-'
        '${duaDigit(waktu.hour)}${duaDigit(waktu.minute)}';
  }
}
