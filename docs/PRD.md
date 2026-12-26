# Product Requirements Document (PRD) — Giliran Air Subak

- **Aplikasi:** Giliran Air Subak (Android, Offline-First)
- **Nama / NIM:** I Putu Reynaldi Rian Ariana / `2401020028`
- **Mata Kuliah / Kelas:** `IF23P1903 — TI PAGI1`
- **Lokasi Proyek:** `C:\Users\ASUS\projects\giliran_air_subak`
- **Versi Dokumen:** 1.1 (Revisi Disetujui — Siap Tahap 3)
- **Stack:** Flutter `3.50.4` (Dart 3), Android SDK `36.0.0`, `sqflite`, `path`, `provider`, `intl`, Material 3

---

## 1. Ringkasan Aplikasi & Daftar Fitur Wajib

**Giliran Air Subak** membantu pengurus subak (*pekaseh*) mengelola petak sawah *krama subak*, menjadwalkan distribusi air irigasi secara adil dalam siklus 72 jam (pembulatan 15 menit), menghitung iuran air proporsional Rp15.000 per 10 are, serta mencatat pelanggaran giliran air dengan denda progresif (Rp50.000 lalu 2× lipat per pelanggaran berikutnya) yang otomatis reset saat berganti **Musim Tanam**.

### Fitur Wajib
| Kode | Fitur | Deskripsi Ringkas |
| --- | --- | --- |
| F-01 | Manajemen Musim Tanam | Tambah & pilih musim tanam aktif; mengganti musim otomatis mereset hitungan pelanggaran per petak |
| F-02 | Dasbor Ringkasan Subak | Ringkasan musim aktif, jumlah petak aktif, total luas, jadwal berjalan/berikutnya, total iuran & denda |
| F-03 | CRUD Petak Sawah | Tambah, lihat, cari/filter, ubah, dan hapus petak sawah (`AlertDialog` + `SnackBar`) dengan validasi form tegas |
| F-04 | Generator & Pelacakan Jadwal 72 Jam | Hitung jadwal proporsional 72 jam (kelipatan 15 menit) urut hulu-ke-hilir, ubah status realisasi, dan reset siklus |
| F-05 | CRUD Iuran Proporsional & Pelanggaran Denda Progresif | Buat tagihan massal/satuan (Rp15.000/10 are), catat pelanggaran (Rp50.000 × 2^(n-1) per musim), tandai lunas, ubah, dan hapus |
| F-06 | Persistensi SQLite Offline-First | Seluruh data tersimpan di `giliran_air_subak.db` (`sqflite`) dan bertahan setelah *force close* |
| F-07 | State Tampilan Lengkap & *Live-Edit* | Seluruh layar menangani **loading**, **empty**, **error + coba lagi**; logika bisnis Dart murni di `SubakLogic` |

### Struktur Arsitektur Kode (`lib/`)
```text
lib/
├── main.dart                       # ChangeNotifierProvider, ThemeData M3, MainShell (NavigationBar 4 layar)
├── models/
│   ├── musim_tanam.dart            # Immutable model MusimTanam (fromMap, toMap, copyWith)
│   ├── petak_sawah.dart            # Immutable model PetakSawah (fromMap, toMap, copyWith)
│   ├── jadwal_giliran.dart         # Immutable model JadwalGiliran + enum StatusGiliran
│   ├── tagihan_iuran.dart          # Immutable model TagihanIuran + enum StatusBayar
│   └── pelanggaran_air.dart        # Immutable model PelanggaranAir (pelanggaranKe, nominalDenda, statusBayar)
├── services/
│   ├── subak_logic.dart            # Aturan bisnis Dart murni & konstanta terpusat (siap live-edit)
│   ├── subak_repository.dart       # Antarmuka abstrak akses data (memudahkan widget test & decoupling)
│   └── database_helper.dart        # Implementasi sqflite (giliran_air_subak.db, foreign_keys ON, CRUD)
├── providers/
│   └── subak_provider.dart         # ChangeNotifier (isLoading, errorMessage, musim aktif, CRUD tersinkron)
├── screens/
│   ├── dashboard_screen.dart       # Layar 1: Beranda / Dasbor Subak & Pemilih Musim Tanam
│   ├── petak_list_screen.dart      # Layar 2: Daftar Petak Sawah (+ filter & pencarian)
│   ├── petak_form_screen.dart      # Form Tambah/Ubah Petak (via Navigator.push)
│   ├── jadwal_screen.dart          # Layar 3: Jadwal Giliran Air 72 Jam
│   ├── iuran_pelanggaran_screen.dart # Layar 4: Iuran Proporsional & Pelanggaran Denda Progresif
│   ├── iuran_form_screen.dart      # Form Tambah/Ubah Tagihan Iuran (via Navigator.push)
│   └── pelanggaran_form_screen.dart # Form Catat/Ubah Pelanggaran Air (via Navigator.push)
└── widgets/
    ├── formatters.dart             # Helper format Rupiah, durasi (mis. 28j 45m), & tanggal Indonesia
    ├── state_views.dart            # Komponen reusable LoadingView, EmptyStateView, ErrorStateView
    └── summary_card.dart           # Kartu ringkasan metrik Material 3
```

---

## 2. Konstanta & Rumus Aturan Bisnis (`lib/services/subak_logic.dart`)

Kelas `SubakLogic` ditulis dalam **Dart murni** (tanpa impor `package:flutter/...`). Seluruh konstanta dipusatkan untuk mendukung *live-edit* saat demo:

```dart
class SubakLogic {
  static const int durasiSiklusJam = 72;
  static const int durasiSiklusMenit = durasiSiklusJam * 60; // 4320 menit
  static const int intervalPembulatanMenit = 15;
  static const int minimalDurasiMenit = 15;

  static const double satuanLuasIuranAre = 10.0;
  static const int tarifIuranPerSatuan = 15000; // Rp15.000 per 10 are (proporsional)

  static const int dendaDasarPelanggaran = 50000; // Pelanggaran ke-1 = Rp50.000
  static const int pengaliDendaPelanggaran = 2;   // 2x lipat per pelanggaran berikutnya di musim sama
}
```

### 2.1 Rumus Jatah Durasi Giliran Air (Siklus 72 Jam & Pembulatan 15 Menit)
1. **Validasi:** Jika `luasAre <= 0` atau `totalLuasAre <= 0`, lempar `ArgumentError`.
2. **Durasi mentah (menit):**
   $$\text{menitMentah} = \frac{\text{luasAre}}{\text{totalLuasAre}} \times (\text{durasiSiklusJam} \times 60)$$
3. **Pembulatan ke kelipatan 15 menit terdekat (minimal 15 menit):**
   $$\text{durasiBulat} = \max\left(\text{minimalDurasiMenit},\; \text{round}\left(\frac{\text{menitMentah}}{\text{intervalPembulatanMenit}}\right) \times \text{intervalPembulatanMenit}\right)$$

### 2.2 Rumus Penyusunan Jadwal Siklus Penuh (`buatJadwalSiklus`)
1. Saring hanya petak dengan `isAktif == true` dan `luasAre > 0`. Jika kosong, kembalikan `[]`.
2. Urutkan petak berdasarkan `urutanGiliran` menaik (hulu → hilir), dengan `id` menaik sebagai pemecah seri.
3. Hitung `durasiBulat` tiap petak sesuai Rumus 2.1.
4. **Penyesuaian sisa pembulatan:** Hitung `selisih = durasiSiklusMenit - sum(durasiBulat)`. Jika `selisih != 0`, sesuaikan pada petak terakhir (atau petak berdurasi terbesar jika petak terakhir akan kurang dari `minimalDurasiMenit`) agar total 1 siklus selalu tepat **72 jam (4.320 menit)** dan setiap slot kelipatan 15 menit.
5. Susun waktu beruntun mulai dari `waktuMulai` sampai `waktuMulai + Duration(hours: 72)`.

### 2.3 Rumus Iuran Air Proporsional (Rp15.000 per 10 Are)
1. **Validasi:** Jika `luasAre <= 0`, lempar `ArgumentError`.
2. **Rumus proporsional:**
   $$\text{iuranPokok} = \text{round}\left(\frac{\text{luasAre}}{\text{satuanLuasIuranAre}} \times \text{tarifIuranPerSatuan}\right)$$
   - Contoh wajib: `35 are` → `(35 / 10) × 15.000` = **Rp52.500**.

### 2.4 Rumus Denda Pelanggaran Progresif & Reset Musim Tanam
1. **Validasi:** Jika `pelanggaranKe < 0`, lempar `ArgumentError`. Jika `pelanggaranKe == 0`, kembalikan `0`.
2. **Denda untuk pelanggaran ke-$n$ ($n \ge 1$) dalam musim tanam yang sama:**
   $$\text{denda}(n) = \text{dendaDasarPelanggaran} \times \text{pengaliDendaPelanggaran}^{n - 1}$$
   - Pelanggaran ke-1: `50.000 × 2^0` = **Rp50.000**
   - Pelanggaran ke-2: `50.000 × 2^1` = **Rp100.000**
   - Pelanggaran ke-3: `50.000 × 2^2` = **Rp200.000**
3. **Reset saat ganti Musim Tanam (`hitungNomorPelanggaranBerikutnya`):**
   - Nomor pelanggaran berikutnya untuk `petakId` pada `musimTanamId` dihitung dari jumlah pelanggaran petak tersebut **hanya pada `musimTanamId` yang bersangkutan** ditambah 1.
   - Saat berganti ke `musimTanamId` baru, jumlah pelanggaran sebelumnya pada musim baru = `0`, sehingga pelanggaran berikutnya otomatis kembali menjadi **ke-1 (Rp50.000)**.

### 2.5 Tabel Contoh Uji Wajib (Termasuk Contoh Uji PDF)
| No | Skenario Uji | Input | Output yang Diharapkan |
| --- | --- | --- | --- |
| T-01 | **Contoh Wajib PDF — Siklus 72 jam & pembulatan 15 menit** | Petak A=**40 are**, B=**35 are**, C=**25 are** (total 100 are), mulai `2026-05-01 06:00` | A = **1.725 mnt (28j 45m)**, B = **1.515 mnt (25j 15m)**, C = **1.080 mnt (18j 0m)**; total = **4.320 mnt (72 jam)**; selesai `2026-05-04 06:00` |
| T-02 | **Contoh Wajib PDF — Iuran proporsional Rp15.000/10 are** | Luas = **35 are** (serta 10, 25, 40 are) | 35 are = **Rp52.500**; 10 are = Rp15.000; 25 are = Rp37.500; 40 are = Rp60.000 |
| T-03 | **Contoh Wajib PDF — Denda pelanggaran progresif 2× lipat** | Pelanggaran ke-1, ke-2, ke-3 dalam musim sama | ke-1 = **Rp50.000**, ke-2 = **Rp100.000**, ke-3 = **Rp200.000** |
| T-04 | **Reset hitungan denda saat ganti Musim Tanam** | Petak 1 sudah 3 pelanggaran di Musim A (`musimId=1`), lalu melanggar di Musim B (`musimId=2`) | Pada Musim B nomor pelanggaran = **1** dan nominal denda = **Rp50.000** (reset) |
| T-05 | Penyesuaian sisa pembulatan 15 menit & minimal 15 menit | (a) 10, 10, 15 are (total 35 are); (b) 1 are dari total 1.000 are | (a) 1.230, 1.230, 1.860 mnt (total 4.320 mnt); (b) minimal **15 menit** |
| T-06 | Pengurutan hulu-ke-hilir & filter petak nonaktif | Petak urutan 3 (aktif), urutan 1 (aktif), urutan 2 (nonaktif) | Jadwal hanya memuat urutan 1 lalu urutan 3; petak nonaktif dilewati |
| T-07 | Validasi input tidak valid | `luasAre <= 0`, `totalLuasAre <= 0`, `pelanggaranKe < 0`, atau petak aktif kosong | Fungsi hitung melempar `ArgumentError`; `buatJadwalSiklus([])` mengembalikan `[]` |

---

## 3. Skema Database SQLite (`giliran_air_subak.db`)

- **Versi Skema:** `3` (migrasi aman otomatis `v1 → v2 → v3` lewat `onUpgrade` yang merapikan data duplikat lama sebelum memasang `UNIQUE INDEX`)
- **Konfigurasi Wajib:** `PRAGMA foreign_keys = ON;` pada `onConfigure`.
- **Daftar `UNIQUE INDEX` Integritas Data:**
  1. `idx_petak_sawah_urutan_unique` pada `petak_sawah(urutan_giliran)`
  2. `idx_petak_sawah_nama_unique` pada `petak_sawah(LOWER(TRIM(nama_petak)))` *(sedangkan `nama_petani` tetap boleh duplikat)*
  3. `idx_musim_tanam_nama_unique` pada `musim_tanam(LOWER(TRIM(nama_musim)))`
  4. `idx_tagihan_iuran_musim_petak_unique` pada `tagihan_iuran(musim_tanam_id, petak_id)`
  5. `idx_jadwal_giliran_siklus_petak_unique` pada `jadwal_giliran(LOWER(TRIM(kode_siklus)), petak_id)` dan `idx_jadwal_giliran_musim_petak_unique` pada `jadwal_giliran(musim_tanam_id, petak_id)`
  6. `idx_pelanggaran_air_urutan_unique` pada `pelanggaran_air(musim_tanam_id, petak_id, pelanggaran_ke)` *(penomoran ulang otomatis `1..N` saat pelanggaran dihapus)*
- **Seed Musim Default:** Saat database pertama kali dibuat (atau bila tabel `musim_tanam` kosong), secara otomatis tersedia 1 musim default `"MT I 2026 (Rendeng)"` berstatus aktif agar pengguna dapat langsung membuat petak, jadwal, iuran, dan pelanggaran tanpa hambatan, namun tetap bisa menambah/mengganti musim tanam kapan saja.

### 3.1 Tabel `musim_tanam`
| Kolom | Tipe SQLite | Constraint / Default | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik musim tanam |
| `nama_musim` | `TEXT` | `NOT NULL` (`UNIQUE` via `LOWER(TRIM)`) | Nama musim (unik, mis. `MT I 2026 (Rendeng)`) |
| `tanggal_mulai` | `TEXT` | `NOT NULL` | Tanggal mulai musim (`YYYY-MM-DD`) |
| `tanggal_selesai` | `TEXT` | `NULL` | Tanggal selesai musim (opsional) |
| `is_aktif` | `INTEGER` | `NOT NULL DEFAULT 0` | `1` = musim aktif saat ini |
| `catatan` | `TEXT` | `NULL` | Keterangan musim tanam |

### 3.2 Tabel `petak_sawah`
| Kolom | Tipe SQLite | Constraint / Default | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik petak sawah |
| `nama_petani` | `TEXT` | `NOT NULL` | Nama *krama subak* |
| `nama_petak` | `TEXT` | `NOT NULL` (`UNIQUE` via `LOWER(TRIM)`) | Nama/kode petak sawah (unik tidak peka huruf besar/kecil) |
| `blok_tempek` | `TEXT` | `NOT NULL` | Wilayah saluran (*tempek*) |
| `luas_are` | `REAL` | `NOT NULL CHECK(luas_are > 0)` | Luas sawah (are) |
| `urutan_giliran` | `INTEGER` | `NOT NULL UNIQUE CHECK(urutan_giliran >= 1)` | Urutan hulu ke hilir (unik per petak) |
| `is_aktif` | `INTEGER` | `NOT NULL DEFAULT 1` | `1` = aktif, `0` = nonaktif |
| `catatan` | `TEXT` | `NULL` | Catatan pintu air |
| `created_at` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 |
| `updated_at` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 |

### 3.3 Tabel `jadwal_giliran`
| Kolom | Tipe SQLite | Constraint / Default | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik slot jadwal |
| `musim_tanam_id` | `INTEGER` | `NOT NULL`, `FK → musim_tanam(id) ON DELETE CASCADE` | Musim tanam siklus |
| `kode_siklus` | `TEXT` | `NOT NULL` | Kode siklus (mis. `SIKLUS-20260501-0600`) |
| `petak_id` | `INTEGER` | `NOT NULL`, `FK → petak_sawah(id) ON DELETE CASCADE` | Relasi ke petak sawah |
| `urutan_slot` | `INTEGER` | `NOT NULL` | Urutan pelaksanaan slot |
| `luas_saat_jadwal` | `REAL` | `NOT NULL` | Snapshot luas saat generate |
| `durasi_menit` | `INTEGER` | `NOT NULL` | Durasi (kelipatan 15 menit) |
| `waktu_mulai` | `TEXT` | `NOT NULL` | ISO-8601 |
| `waktu_selesai` | `TEXT` | `NOT NULL` | ISO-8601 |
| `status` | `TEXT` | `NOT NULL DEFAULT 'terjadwal'` | `terjadwal` \| `berjalan` \| `selesai` \| `terlewat` |
| `catatan` | `TEXT` | `NULL` | Catatan lapangan |

### 3.4 Tabel `tagihan_iuran`
| Kolom | Tipe SQLite | Constraint / Default | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik tagihan |
| `musim_tanam_id` | `INTEGER` | `NOT NULL`, `FK → musim_tanam(id) ON DELETE CASCADE` | Musim tanam tagihan |
| `petak_id` | `INTEGER` | `NOT NULL`, `FK → petak_sawah(id) ON DELETE CASCADE` | Relasi ke petak sawah |
| `luas_are` | `REAL` | `NOT NULL` | Snapshot luas sawah |
| `nominal_iuran` | `INTEGER` | `NOT NULL` | Hasil proporsional `Rp15.000 / 10 are` |
| `tanggal_jatuh_tempo` | `TEXT` | `NOT NULL` | Batas bayar (`YYYY-MM-DD`) |
| `status_bayar` | `TEXT` | `NOT NULL DEFAULT 'belum_lunas'` | `belum_lunas` \| `lunas` |
| `tanggal_bayar` | `TEXT` | `NULL` | Tanggal pelunasan (ISO-8601) |
| `catatan` | `TEXT` | `NULL` | Catatan tagihan |

### 3.5 Tabel `pelanggaran_air`
| Kolom | Tipe SQLite | Constraint / Default | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID unik pelanggaran |
| `musim_tanam_id` | `INTEGER` | `NOT NULL`, `FK → musim_tanam(id) ON DELETE CASCADE` | Musim tanam (kunci reset hitungan) |
| `petak_id` | `INTEGER` | `NOT NULL`, `FK → petak_sawah(id) ON DELETE CASCADE` | Relasi ke petak sawah |
| `pelanggaran_ke` | `INTEGER` | `NOT NULL CHECK(pelanggaran_ke >= 1)` | Urutan pelanggaran di musim ini (1, 2, 3, ...) |
| `nominal_denda` | `INTEGER` | `NOT NULL` | `50.000 × 2^(pelanggaran_ke - 1)` |
| `jenis_pelanggaran` | `TEXT` | `NOT NULL` | Deskripsi pelanggaran (mis. Buka pintu air luar jadwal) |
| `tanggal_pelanggaran` | `TEXT` | `NOT NULL` | Tanggal kejadian (`YYYY-MM-DD`) |
| `status_bayar` | `TEXT` | `NOT NULL DEFAULT 'belum_lunas'` | `belum_lunas` \| `lunas` |
| `catatan` | `TEXT` | `NULL` | Catatan tambahan |

---

## 4. Arsitektur Layar (4 Layar Utama + Form Pendukung)

- **Tema Material 3:** `ThemeData(colorSchemeSeed: const Color(0xFF2E7D32), useMaterial3: true)`.
- **Navigasi Utama (`NavigationBar` 4 tab):**
  1. **Beranda** (`DashboardScreen`)
  2. **Petak** (`PetakListScreen` → `PetakFormScreen`)
  3. **Jadwal** (`JadwalScreen`)
  4. **Iuran & Denda** (`IuranPelanggaranScreen` → `IuranFormScreen`, `PelanggaranFormScreen`)

### 4.1 Layar 1 — Beranda (`DashboardScreen`)
- Banner **Musim Tanam Aktif** dengan tombol **"Kelola / Ganti Musim"** (`Key('btn_kelola_musim')`) yang membuka bottom sheet/dialog untuk memilih musim lain atau menambah **Musim Tanam Baru** (beserta info bahwa mengganti musim mereset hitungan pelanggaran ke-1).
- Grid ringkasan 2×2: Petak Aktif, Total Luas (are), Total Iuran Musim Ini, dan Total Denda Pelanggaran Musim Ini.
- Kartu **Jadwal Giliran Berjalan / Berikutnya** + kartu **Aturan Subak Aktif** (otomatis membaca konstanta `SubakLogic`) + tombol aksi cepat.
- State lengkap: `LoadingView`, *empty prompt* jika petak kosong, `ErrorStateView` + Coba Lagi.

### 4.2 Layar 2 — Petak Sawah (`PetakListScreen` + `PetakFormScreen`)
- Pencarian nama petani/petak/blok, filter `ChoiceChip` (Semua / Aktif / Nonaktif), daftar kartu petak menampilkan estimasi jatah air (mis. `28j 45m`) & iuran proporsional (mis. `Rp52.500`), tombol edit, tombol hapus (`AlertDialog` + `SnackBar`), dan FAB `Key('fab_tambah_petak')`.
- `PetakFormScreen` memakai `GlobalKey<FormState>` dengan `Key` eksplisit: `field_nama_petani`, `field_nama_petak`, `field_blok_tempek`, `field_luas_are`, `field_urutan_giliran`, `switch_petak_aktif`, `field_catatan_petak`, dan `btn_simpan_petak`.
- State lengkap: `LoadingView`, `EmptyStateView`, `ErrorStateView`.

### 4.3 Layar 3 — Jadwal Giliran 72 Jam (`JadwalScreen`)
- Menampilkan siklus 72 jam pada **Musim Tanam Aktif** dengan progress bar slot selesai.
- Tombol **"Buat Siklus 72 Jam"** (`Key('btn_generate_jadwal')`) memilih tanggal & jam mulai → hitung proporsional kelipatan 15 menit → simpan ke SQLite.
- Aksi tiap slot: ubah status (*Terjadwal* → *Berjalan* → *Selesai* / *Terlewat*) + catatan lapangan, serta tombol hapus/reset siklus (`AlertDialog` + `SnackBar`).
- State lengkap: `LoadingView`, `EmptyStateView`, `ErrorStateView`.

### 4.4 Layar 4 — Iuran & Pelanggaran (`IuranPelanggaranScreen` + `IuranFormScreen` + `PelanggaranFormScreen`)
- Header menampilkan **Musim Tanam Aktif** + tombol ganti musim.
- `SegmentedButton` memilih tampilan **Iuran Air** atau **Pelanggaran & Denda**:
  - **Iuran Air:** Ringkasan total/lunas/belum lunas, tombol **"Generate Iuran Musim Ini"** (membuat tagihan proporsional Rp15.000/10 are untuk seluruh petak aktif), FAB tambah satuan, tandai lunas, ubah, dan hapus (`AlertDialog` + `SnackBar`).
  - **Pelanggaran & Denda:** Ringkasan jumlah pelanggaran & total denda musim aktif, daftar pelanggaran ber-badge **"Pelanggaran ke-N"** & nominal denda (Rp50.000 / Rp100.000 / Rp200.000), FAB **"Catat Pelanggaran"** (`Key('fab_tambah_pelanggaran')`) yang menampilkan preview otomatis pelanggaran ke-$n$ dan nominal denda untuk petak terpilih di musim aktif, tandai denda lunas, dan hapus (`AlertDialog` + `SnackBar`).
- State lengkap: `LoadingView`, `EmptyStateView`, `ErrorStateView`.

---

## 5. Rencana Pengujian Otomatis

### 5.1 Unit Test Aturan Bisnis (`test/subak_logic_test.dart` — 7 Grup Uji)
1. **Contoh Wajib PDF — Siklus 72 jam & pembulatan 15 menit:** `40 / 35 / 25 are` → `28j 45m` (1.725 mnt), `25j 15m` (1.515 mnt), `18j 0m` (1.080 mnt); total tepat 4.320 mnt (72 jam).
2. **Contoh Wajib PDF — Iuran proporsional Rp15.000/10 are:** `35 are` → `Rp52.500` (+ uji 10, 25, 40 are).
3. **Contoh Wajib PDF — Denda progresif 2× lipat:** pelanggaran ke-1 = `Rp50.000`, ke-2 = `Rp100.000`, ke-3 = `Rp200.000`, ke-4 = `Rp400.000`.
4. **Reset pelanggaran saat ganti Musim Tanam:** petak yang sudah 3× melanggar di Musim 1 kembali ke pelanggaran ke-1 (`Rp50.000`) saat melanggar di Musim 2.
5. **Penyesuaian sisa pembulatan 15 menit & batas minimum 15 menit:** 10/10/15 are tetap total 4.320 mnt; 1 are dari 1.000 are mendapat minimal 15 mnt.
6. **Pengurutan hulu-ke-hilir & pengecualian petak nonaktif.**
7. **Validasi input tidak valid** (`luasAre <= 0`, `totalLuasAre <= 0`, `pelanggaranKe < 0`, daftar kosong).

### 5.2 Widget Test (`test/widget_test.dart`)
Menggunakan `SubakProvider` + `InMemorySubakRepository`:
1. Verifikasi 4 tab `NavigationBar` dan *empty state* awal.
2. Validasi form kosong di `PetakFormScreen` menolak submit dan menampilkan error bahasa Indonesia.
3. Alur tambah petak sawah (`35 are`) berhasil tampil di `PetakListScreen` dengan estimasi iuran **Rp52.500**.
