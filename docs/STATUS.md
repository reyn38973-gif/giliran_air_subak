# Status Pengerjaan — Giliran Air Subak

- **Aplikasi:** Giliran Air Subak
- **Nama / NIM:** I Putu Reynaldi Rian Ariana / `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Lokasi Proyek:** `C:\Users\ASUS\projects\giliran_air_subak`
- **Lingkungan:** Flutter `3.50.4`, Android SDK `36.0.0` *(cek ulang `flutter doctor` dilewati sesuai arahan user)*
- **Stack:** Flutter (Dart 3) + `sqflite` + `path` + `provider` + `intl` + Material 3 (*Modern Organic Subak Theme*)
- **Pembaruan Terakhir:** 2026-12-26

## Pelacak Tahap
| Tahap | Kode | Status | Catatan |
| --- | --- | --- | --- |
| Tahap 0 — Cek Lingkungan | `env_check` | `skipped` | Dilewati sesuai arahan user (Flutter 3.50.4 & Android SDK 36.0.0 sudah siap) |
| Tahap 1 — Intake (Brief) | `intake` | `done` | `docs/brief.md` selesai |
| Tahap 2 — Design (PRD & UI) | `design` | `done` | `docs/PRD.md` selesai (skema SQLite v3, rumus, 4 layar, rencana uji) |
| Tahap 3 — Build (sqflite + Provider + 4 Layar) | `build` | `done` | 5 model immutable, `SubakLogic` Dart murni, `DatabaseHelper` (`sqflite` v3), `SubakProvider`, 4 layar utama + 3 form + tema Modern Organic Subak |
| Tahap 4 — Test (Unit & Widget Test) | `test` | `done` | 13 unit test (`subak_logic_test.dart`) + 7 widget/provider test (`widget_test.dart`) |
| Tahap 5 — Fix & Verifikasi (Gerbang 2) | `fix` | `done` | Audit menyeluruh 5 area & redesign UI selesai, terverifikasi manual di emulator + 5 screenshot tersimpan |
| Tahap 6 — Dokumentasi & APK Release | `release` | `done` | `README.md` lengkap (5 screenshot tertaut), `app-release.apk` terbangun & terverifikasi, commit akhir selesai |

## Ringkasan Akhir Proyek
- **Fitur Selesai:**
  - Manajemen **Musim Tanam** (tambah, pilih aktif, hapus aman dengan perpindahan otomatis, reset hitungan pelanggaran ke-1 saat ganti musim).
  - **CRUD Petak Sawah** lengkap dengan validasi keunikan `nama_petak` (`LOWER(TRIM)`) dan `urutan_giliran`, serta pencarian & filter status.
  - **Generator Jadwal Siklus 72 Jam** proporsional berpembulatan 15 menit (urut hulu ke hilir, status realisasi, reset siklus).
  - **Iuran Air Proporsional** (`Rp15.000 / 10 are`) satuan & massal (cegah duplikat + info dibuat/dilewati) serta **Pelanggaran Air** denda progresif (`Rp50.000`, lalu 2× lipat per pelanggaran, penomoran ulang otomatis saat hapus tengah).
  - **Tema Modern Organic Subak** (Material 3, offline-safe, 4 layar utama + 3 form + state *loading/empty/error*).
- **Hasil Verifikasi Otomatis:**
  - `dart format lib test`: 25 file rapi.
  - `dart analyze --fatal-infos lib test` & `flutter analyze`: **No issues found! (0 error, 0 warning)**.
  - `flutter test`: **20/20 tests passed!**
- **Artefak APK Release:**
  - Lokasi: `build/app/outputs/flutter-apk/app-release.apk`
  - Ukuran: ~`49.4 MB`
- **Screenshot (`screenshots/`):**
  - `01_beranda.png`, `02_petak.png`, `03_jadwal.png`, `04-1_iuran_tagihan.png`, `04-2_iuran_Pelanggaran.png`

## File Kunci untuk Persiapan Demo *Live-Edit* & Tanya Jawab Kode
1. **Aturan Bisnis & Konstanta *Live-Edit*:** `lib/services/subak_logic.dart`
   - Ubah `durasiSiklusJam` (72), `intervalPembulatanMenit` (15), `tarifIuranPerSatuan` (15000), `satuanLuasIuranAre` (10.0), `dendaDasarPelanggaran` (50000), atau `pengaliDendaPelanggaran` (2), lalu verifikasi instan lewat `flutter test`.
2. **Persistensi SQLite & Migrasi v3:** `lib/services/database_helper.dart` & `lib/services/subak_repository.dart`
   - 5 tabel + `PRAGMA foreign_keys = ON` + `UNIQUE INDEX` + transaksi renumber pelanggaran.
3. **State Management & Validasi Duplikasi:** `lib/providers/subak_provider.dart`
   - `ChangeNotifier` dengan `isLoading`, `errorMessage`, `loadAllData()`, dan pengecekan keunikan `LOWER(TRIM)`.
4. **Tema & 4 Layar Utama:** `lib/theme/subak_theme.dart`, `lib/main.dart`, `lib/screens/dashboard_screen.dart`, `lib/screens/petak_list_screen.dart`, `lib/screens/jadwal_screen.dart`, `lib/screens/iuran_pelanggaran_screen.dart`.
5. **Pengujian Otomatis:** `test/subak_logic_test.dart` (13 unit test) & `test/widget_test.dart` (7 widget/provider test).
