# Status Pengerjaan — Giliran Air Subak

- **Aplikasi:** Giliran Air Subak
- **Nama / NIM:** I Putu Reynaldi Rian Ariana / `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Lokasi Proyek:** `C:\Users\ASUS\projects\giliran_air_subak`
- **Lingkungan:** Flutter `3.50.4`, Android SDK `36.0.0` *(cek ulang `flutter doctor` dilewati sesuai arahan user)*
- **Stack:** Flutter (Dart 3) + `sqflite` + `path` + `provider` + `intl` + Material 3
- **Pembaruan Terakhir:** 2026-12-25

## Pelacak Tahap
| Tahap | Kode | Status | Catatan |
| --- | --- | --- | --- |
| Tahap 0 — Cek Lingkungan | `env_check` | `skipped` | Dilewati sesuai arahan user (Flutter 3.50.4 & Android SDK 36.0.0 sudah siap) |
| Tahap 1 — Intake (Brief) | `intake` | `done` | `docs/brief.md` diperbarui sesuai revisi Gerbang 1 |
| Tahap 2 — Design (PRD & UI) | `design` | `done` | `docs/PRD.md` v1.1 disetujui & diperbarui |
| Tahap 3 — Build (sqflite + Provider + 4 Layar) | `build` | `done` | 5 model immutable, `SubakLogic` Dart murni, `DatabaseHelper` (`sqflite`), `SubakProvider`, 4 layar utama + 3 layar form + bottom sheet Musim Tanam |
| Tahap 4 — Test (Unit & Widget Test) | `test` | `done` | 8 unit test (`subak_logic_test.dart`) + 1 widget test (`widget_test.dart`) selesai |
| Tahap 5 — Fix & Verifikasi (Gerbang 2) | `fix` | `waiting_approval` | Perbaikan `heroTag` FAB, scroll form, dan validasi `UNIQUE` `urutan_giliran` (form + provider + SQLite v2) selesai; `dart analyze --fatal-infos`, `flutter analyze` (0 issues), `flutter test` (11/11 passed). Menunggu konfirmasi user di **Gerbang 2** |
| Tahap 6 — Dokumentasi & APK Release | `release` | `pending` | Menunggu konfirmasi Gerbang 2 & minimal 4 screenshot di `screenshots/` |

## Hasil Verifikasi Otomatis (Tahap 4 & 5)
- `dart format lib test`: 23 file terformat rapi.
- `dart analyze --fatal-infos lib test`: **No issues found!**
- `flutter analyze`: **No issues found!**
- `flutter test`: **11/11 tests passed!**
  - 8 unit test aturan bisnis (`test/subak_logic_test.dart`), termasuk seluruh contoh wajib PDF:
    - `40 / 35 / 25 are` → `28j 45m`, `25j 15m`, `18j` (total 4.320 menit / 72 jam)
    - `35 are` → iuran proporsional `Rp52.500`
    - Pelanggaran ke-1 `Rp50.000`, ke-2 `Rp100.000`, ke-3 `Rp200.000`
    - Reset otomatis ke-1 (`Rp50.000`) saat ganti Musim Tanam
  - 3 tes di `test/widget_test.dart`: verifikasi 4 tab + validasi form kosong + tambah petak 35 are (`Rp52.500`), widget test penolakan `urutan_giliran` duplikat + izin self-edit, serta unit test `SubakProvider` untuk penolakan `DuplicateUrutanException`.

## Checklist Gerbang 2 (Verifikasi Manual User)
1. Jalankan `flutter run` di emulator/HP Android dari folder `C:\Users\ASUS\projects\giliran_air_subak`.
2. Uji tambah petak (mis. 40, 35, 25 are), generate jadwal siklus 72 jam, buat tagihan iuran & catat pelanggaran (hingga ke-3 dan coba ganti Musim Tanam untuk cek reset).
3. Lakukan *force close* aplikasi lalu buka kembali untuk memastikan data SQLite tetap tersimpan.
4. Simpan minimal 4 screenshot aplikasi ke folder `screenshots/` lalu beri konfirmasi agar saya lanjut ke Tahap 6 (`README.md` & `flutter build apk --release`).
