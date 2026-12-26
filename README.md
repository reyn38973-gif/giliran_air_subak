# Giliran Air Subak

Aplikasi mobile Android **offline-first** berbasis **Flutter (Dart 3)** untuk membantu *Pekaseh* (pengurus subak) mengelola petak sawah *krama subak*, menyusun jadwal giliran aliran air secara adil dalam siklus 72 jam, serta mencatat iuran air proporsional dan denda pelanggaran progresif per musim tanam.

## Identitas Mahasiswa
- **Nama Lengkap:** I Putu Reynaldi Rian Ariana
- **NIM:** `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Framework & SDK:** Flutter `3.50.4` (Dart 3), Android SDK `36.0.0`
- **Stack Utama:** `sqflite`, `path`, `provider`, `intl`, Material 3 (*Modern Organic Subak Theme*)

---

## Fitur Utama
1. **Manajemen Musim Tanam:** Membuat, memilih, dan menghapus musim tanam (dengan proteksi agar minimal 1 musim tetap tersedia serta perpindahan musim aktif otomatis). Mengganti musim tanam otomatis mereset hitungan pelanggaran ke-1.
2. **Dasbor Ringkasan Subak (Layar Beranda):** Menampilkan musim tanam aktif, status siklus 72 jam, kartu *Bento* ringkasan luas & iuran/denda, kapsul progres, aksi cepat, dan ringkasan konstanta aturan subak aktif.
3. **CRUD Petak Sawah (Layar Petak):** Tambah, lihat, cari, filter (*Semua*, *Aktif*, *Nonaktif*), ubah, dan hapus data petak sawah lengkap dengan validasi keunikan `nama_petak` (*case-insensitive + trim*) dan `urutan_giliran` (sedangkan `nama_petani` tetap boleh sama untuk beberapa petak).
4. **Penjadwalan Otomatis Siklus 72 Jam (Layar Jadwal):** Membagi siklus **72 jam (4.320 menit)** secara proporsional terhadap luas petak aktif dengan pembulatan kelipatan **15 menit** urut dari hulu ke hilir, dilengkapi pembaruan status (*Terjadwal*, *Berjalan*, *Selesai*, *Terlewat*) dan reset siklus.
5. **Iuran Proporsional & Denda Progresif (Layar Iuran):**
   - Generate tagihan massal maupun satuan dengan tarif proporsional **Rp15.000 per 10 are** (mencegah duplikasi tagihan pada petak & musim yang sama).
   - Pencatatan pelanggaran giliran air dengan denda progresif **Rp50.000** (ke-1) lalu **2× lipat** per pelanggaran berikutnya di musim yang sama, termasuk penomoran ulang otomatis bila pelanggaran di tengah urutan dihapus.
6. **Persistensi Lokal Offline-First (`sqflite` v3):** 5 tabel relasional (`musim_tanam`, `petak_sawah`, `jadwal_giliran`, `tagihan_iuran`, `pelanggaran_air`) dengan `PRAGMA foreign_keys = ON` dan `UNIQUE INDEX` sehingga data tetap aman setelah *force close*.

---

## Aturan Bisnis Terpusat (`lib/services/subak_logic.dart`)
Seluruh konstanta dan rumus ditulis sebagai **Dart murni** (tanpa widget Flutter) agar mudah diuji otomatis dan siap *live-edit*:

| Aturan | Konstanta / Rumus | Contoh Uji Wajib |
| --- | --- | --- |
| Siklus Pengairan | `durasiSiklusJam = 72` (4.320 menit) | Petak **40 / 35 / 25 are** → **28j 45m**, **25j 15m**, **18j** (total 72 jam) |
| Pembulatan Durasi | `intervalPembulatanMenit = 15` (min 15 mnt) | Seluruh slot kelipatan 15 menit dan total 1 siklus tepat 4.320 menit |
| Iuran Proporsional | `(luasAre / 10) × Rp15.000` | **35 are** → **Rp52.500** |
| Denda Pelanggaran Progresif | `Rp50.000 × 2^(n - 1)` per musim tanam | ke-1 = **Rp50.000**, ke-2 = **Rp100.000**, ke-3 = **Rp200.000**; reset ke-1 saat ganti Musim Tanam |

---

## Struktur Proyek
```text
giliran_air_subak/
├── lib/
│   ├── main.dart                       # Provider, SubakTheme M3, & navigasi 4 tab
│   ├── theme/
│   │   └── subak_theme.dart            # Palet & ThemeData Modern Organic Subak
│   ├── models/                         # 5 model immutable (fromMap, toMap, copyWith)
│   │   ├── musim_tanam.dart
│   │   ├── petak_sawah.dart
│   │   ├── jadwal_giliran.dart
│   │   ├── tagihan_iuran.dart
│   │   └── pelanggaran_air.dart
│   ├── services/
│   │   ├── subak_logic.dart            # Logika bisnis Dart murni & konstanta terpusat
│   │   ├── subak_repository.dart       # Antarmuka abstrak & custom exceptions
│   │   └── database_helper.dart        # SQLite (sqflite v3, foreign_keys ON, UNIQUE INDEX)
│   ├── providers/
│   │   └── subak_provider.dart         # ChangeNotifier state management & validasi
│   ├── screens/                        # 4 layar utama + 3 layar form Tambah/Ubah
│   │   ├── dashboard_screen.dart
│   │   ├── petak_list_screen.dart
│   │   ├── petak_form_screen.dart
│   │   ├── jadwal_screen.dart
│   │   ├── iuran_pelanggaran_screen.dart
│   │   ├── iuran_form_screen.dart
│   │   └── pelanggaran_form_screen.dart
│   └── widgets/                        # Komponen UI organik, formatter, state views, musim sheet
├── test/
│   ├── subak_logic_test.dart           # 13 unit test aturan bisnis & edge case
│   └── widget_test.dart                # 7 widget & provider test (CRUD, validasi, duplikasi)
├── docs/
│   ├── brief.md                        # Ringkasan kebutuhan & asumsi
│   ├── PRD.md                          # PRD, skema SQLite v3, rumus, & rancangan UI
│   └── STATUS.md                       # Pelacak progres & catatan demo
├── screenshots/                        # Screenshot 4 layar utama aplikasi
├── analysis_options.yaml
└── pubspec.yaml
```

---

## Cara Menjalankan Aplikasi & Pengujian

### 1. Pasang Dependensi & Jalankan di Emulator / Perangkat Android
```bash
flutter pub get
flutter run
```

### 2. Jalankan Analisis Statis & Pengujian Otomatis
```bash
flutter analyze
flutter test
```
Hasil verifikasi: `flutter analyze` **0 issues**, `flutter test` **20/20 passed**.

### 3. Build APK Release
```bash
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`

---

## Unduh APK Release
APK siap pasang (Android release build `v1.0.0`) dapat diunduh melalui GitHub Releases:
- **Release v1.0.0 (`app-release.apk`):** https://github.com/reyn38973-gif/giliran_air_subak/releases/tag/v1.0.0

---

## Screenshot Aplikasi

| 1. Beranda (Dasbor Subak) | 2. Daftar Petak Sawah | 3. Jadwal Giliran 72 Jam |
| :---: | :---: | :---: |
| ![Beranda](screenshots/01_beranda.png) | ![Petak Sawah](screenshots/02_petak.png) | ![Jadwal 72 Jam](screenshots/03_jadwal.png) |

| 4a. Iuran Air Proporsional | 4b. Pelanggaran & Denda Progresif |
| :---: | :---: |
| ![Iuran Air](screenshots/04-1_iuran_tagihan.png) | ![Pelanggaran & Denda](screenshots/04-2_iuran_Pelanggaran.png) |
