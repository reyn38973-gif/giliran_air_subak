# Brief Proyek — Giliran Air Subak

## 1. Identitas Proyek
- **Nama Aplikasi:** Giliran Air Subak
- **Nama Mahasiswa:** I Putu Reynaldi Rian Ariana
- **NIM:** `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Direktori Proyek:** `C:\Users\ASUS\projects\giliran_air_subak` (terpisah dari `C:\flutter`)
- **Platform Target:** Android (offline-first)
- **Lingkungan Pengembangan:** Flutter `3.50.4` (Dart 3), Android SDK `36.0.0` *(cek ulang `flutter doctor` dilewati sesuai arahan user)*
- **Stack Teknis (Terkunci):**
  - Framework: Flutter (Dart 3, null-safe) & Material 3
  - Penyimpanan Lokal: `sqflite` + `path` (SQLite offline-first)
  - State Management: `provider` (`ChangeNotifier` + `ChangeNotifierProvider`)
  - Formatting: `intl` (format tanggal Indonesia & Rupiah)
  - Navigasi: `NavigationBar` Material 3 (4 layar utama) + `Navigator.push` untuk layar form Tambah/Ubah

## 2. Pengguna Sasaran & Tujuan
**Pengguna Sasaran:** *Pekaseh* (ketua/pengurus subak) dan pengurus *tempek* untuk mengelola petak sawah *krama subak*, menjadwalkan giliran air secara adil dalam siklus 72 jam, serta mencatat iuran air dan denda pelanggaran per musim tanam secara offline di perangkat Android.

## 3. Daftar Fitur Wajib
1. **Manajemen Musim Tanam:** Membuat dan memilih **Musim Tanam** aktif (mis. "MT I 2026 — Rendeng", "MT II 2026 — Gadu"). Saat berganti musim tanam, hitungan pelanggaran per petak otomatis reset ke 0 sehingga denda kembali mulai dari Rp50.000.
2. **Manajemen Petak Sawah (CRUD Lengkap):** Tambah, lihat, cari/filter, ubah, dan hapus data petak sawah *krama subak* (nama petani, nama petak, blok/*tempek*, luas dalam are, urutan giliran hulu-ke-hilir, status aktif/nonaktif, catatan).
3. **Penjadwalan Otomatis Siklus Giliran Air 72 Jam:** Menghitung jatah durasi air proporsional terhadap luas seluruh petak aktif dalam **72 jam (4.320 menit)** dengan pembulatan ke **kelipatan 15 menit terdekat** (minimal 15 menit), menyusun jadwal beruntun hulu-ke-hilir, serta mencatat status realisasi (*Terjadwal*, *Berjalan*, *Selesai*, *Terlewat*).
4. **Pengelolaan Iuran Air Proporsional & Denda Pelanggaran Progresif (CRUD Lengkap):**
   - Menghitung iuran air proporsional **Rp15.000 per 10 are** (contoh: 35 are = **Rp52.500**).
   - Mencatat pelanggaran giliran air per petak pada musim tanam aktif dengan denda **Rp50.000** (pelanggaran ke-1) dan **2× lipat** pada tiap pelanggaran berikutnya di musim yang sama (ke-2 = Rp100.000, ke-3 = **Rp200.000**).
5. **Dasbor Ringkasan Subak:** Menampilkan musim tanam aktif, metrik petak & luas, jadwal berjalan/berikutnya, rekap iuran & denda musim aktif, serta pintasan aksi cepat.
6. **Persistensi Lokal (`sqflite`) & State Tampilan Lengkap:** Data tetap tersimpan setelah *force close*, seluruh form tervalidasi (`GlobalKey<FormState>`), hapus memakai `AlertDialog` + `SnackBar`, dan seluruh layar memiliki state **loading**, **empty**, dan **error + coba lagi**.

## 4. Ringkasan Aturan Bisnis Inti & Contoh Uji Wajib
| Aturan | Nilai Terpusat | Contoh Uji Wajib |
| --- | --- | --- |
| Siklus giliran air | **72 jam** (4.320 menit) | Petak 40 / 35 / 25 are (total 100 are) → **28j 45m**, **25j 15m**, **18j** (total 72 jam) |
| Pembulatan durasi | **15 menit** (terdekat, min 15 mnt) | 40% × 4.320 = 1.728 → 1.725 mnt (28j 45m); 35% × 4.320 = 1.512 → 1.515 mnt (25j 15m); 25% × 4.320 = 1.080 mnt (18j) |
| Iuran air proporsional | **Rp15.000 per 10 are** | 35 are → `(35 / 10) × 15.000` = **Rp52.500** |
| Denda pelanggaran progresif | **Rp50.000** (ke-1), **2× lipat** per pelanggaran berikutnya di musim sama | ke-1 = Rp50.000, ke-2 = Rp100.000, ke-3 = **Rp200.000**; ganti Musim Tanam → reset ke-1 = **Rp50.000** |

## 5. Entitas Data Utama
1. **`MusimTanam` (`musim_tanam`):** Periode musim tanam untuk mengelompokkan jadwal, iuran, dan mereset hitungan pelanggaran.
2. **`PetakSawah` (`petak_sawah`):** Master lahan dan anggota *krama subak*.
3. **`JadwalGiliran` (`jadwal_giliran`):** Slot jadwal pengairan siklus 72 jam per musim tanam.
4. **`TagihanIuran` (`tagihan_iuran`):** Tagihan iuran proporsional per petak pada musim tanam tertentu.
5. **`PelanggaranAir` (`pelanggaran_air`):** Catatan pelanggaran giliran air per petak pada musim tanam tertentu dengan perhitungan denda progresif 2× lipat.
