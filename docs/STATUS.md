# Status Pengerjaan — Giliran Air Subak

- **Aplikasi:** Giliran Air Subak
- **Nama / NIM:** I Putu Reynaldi Rian Ariana / `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Lokasi Proyek:** `C:\Users\ASUS\projects\giliran_air_subak`
- **Lingkungan:** Flutter `3.50.4`, Android SDK `36.0.0` *(cek ulang `flutter doctor` dilewati sesuai arahan user)*
- **Stack:** Flutter (Dart 3) + `sqflite` + `path` + `provider` + `intl` + Material 3
- **Pembaruan Terakhir:** 2026-12-26

## Pelacak Tahap
| Tahap | Kode | Status | Catatan |
| --- | --- | --- | --- |
| Tahap 0 — Cek Lingkungan | `env_check` | `skipped` | Dilewati sesuai arahan user (Flutter 3.50.4 & Android SDK 36.0.0 sudah siap) |
| Tahap 1 — Intake (Brief) | `intake` | `done` | `docs/brief.md` diperbarui sesuai revisi Gerbang 1 |
| Tahap 2 — Design (PRD & UI) | `design` | `done` | `docs/PRD.md` diperbarui (termasuk skema SQLite v3 & seluruh `UNIQUE INDEX`) |
| Tahap 3 — Build (sqflite + Provider + 4 Layar) | `build` | `done` | 5 model immutable, `SubakLogic` Dart murni, `DatabaseHelper` (`sqflite` v3), `SubakProvider`, 4 layar utama + 3 form + bottom sheet Musim Tanam |
| Tahap 4 — Test (Unit & Widget Test) | `test` | `done` | 13 unit test (`subak_logic_test.dart`) + 7 widget/provider test (`widget_test.dart`) selesai |
| Tahap 5 — Fix & Verifikasi (Gerbang 2) | `fix` | `waiting_approval` | Audit menyeluruh 5 area (keunikan, validasi angka/trim, SQLite v3 + migrasi aman, renumber pelanggaran, anti-double-submit, overflow UI) selesai; `dart analyze --fatal-infos`, `flutter analyze` (0 issues), `flutter test` (20/20 passed). Menunggu konfirmasi user di **Gerbang 2** |
| Tahap 6 — Dokumentasi & APK Release | `release` | `pending` | Menunggu konfirmasi Gerbang 2 & minimal 4 screenshot di `screenshots/` |

## Hasil Verifikasi Otomatis (Tahap 4 & 5 — Pasca Audit Menyeluruh)
- `dart format lib test`: 23 file terformat rapi.
- `dart analyze --fatal-infos lib test`: **No issues found!**
- `flutter analyze`: **No issues found!**
- `flutter test`: **20/20 tests passed!** (0 warning, 0 error)
  - **13 unit test aturan bisnis (`test/subak_logic_test.dart`)**:
    - Seluruh contoh wajib PDF (`40 / 35 / 25 are` → `28j 45m`, `25j 15m`, `18j`; `35 are` → `Rp52.500`; pelanggaran ke-1 `Rp50.000`, ke-2 `Rp100.000`, ke-3 `Rp200.000`; reset saat ganti musim).
    - Kondisi ekstrem: 0 petak aktif, 1 petak aktif (72 jam penuh), 50 petak kecil (total tepat 4.320 mnt, semua >= 15 mnt), >288 petak & duplikat ID petak ditolak.
    - Validasi `NaN`/`Infinity`, parsing angka koma & titik (`parseLuasAre`, `parseUrutanGiliran`), dan `urutkanUlangPelanggaran` saat pelanggaran di tengah dihapus.
  - **7 widget & provider test (`test/widget_test.dart`)**:
    - 4 tab navigasi, *empty state*, validasi form kosong, tambah petak 35 are (`Rp52.500`).
    - Penolakan `urutan_giliran` duplikat + izin self-edit (Form & Provider).
    - Penolakan `nama_petak` duplikat beda huruf besar/kecil & spasi + izin `nama_petani` sama + izin self-edit (Form & Provider).
    - Penolakan duplikat nama musim tanam (Dialog & Provider) + proteksi hapus musim tunggal + perpindahan musim aktif otomatis.
    - Penolakan duplikat tagihan iuran satuan + ringkasan dibuat/dilewati saat generate massal.
    - Generate jadwal 0 petak aktif, penolakan duplikat `kode_siklus` lintas musim, renumbering pelanggaran saat hapus tengah, serta isolasi data lintas musim.

## Checklist Gerbang 2 (Verifikasi Manual User)
1. Jalankan `flutter run` di emulator/HP Android dari `C:\Users\ASUS\projects\giliran_air_subak` *(tidak wajib menghapus penyimpanan aplikasi karena migrasi SQLite v2 → v3 berjalan otomatis dan aman merapikan data lama)*.
2. Verifikasi seluruh validasi duplikasi (`nama_petak`, `urutan_giliran`, `musim_tanam`, `tagihan_iuran`), *force close* persistensi SQLite, serta renumber denda saat hapus pelanggaran.
3. Simpan minimal 4 screenshot aplikasi ke folder `screenshots/` lalu konfirmasi untuk lanjut ke Tahap 6 (`README.md` & `flutter build apk --release`).
