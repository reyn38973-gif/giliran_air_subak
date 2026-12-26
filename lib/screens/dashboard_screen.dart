import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../theme/subak_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/musim_sheet.dart';
import '../widgets/organic_components.dart';
import '../widgets/state_views.dart';
import '../widgets/summary_card.dart';
import 'iuran_form_screen.dart';
import 'pelanggaran_form_screen.dart';
import 'petak_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onPindahTab});

  final ValueChanged<int> onPindahTab;

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();

    return Scaffold(
      body: SafeArea(
        child: Builder(
          builder: (BuildContext context) {
            if (provider.isLoading) {
              return const LoadingView();
            }
            if (provider.errorMessage != null) {
              return ErrorStateView(
                pesan: provider.errorMessage!,
                onCobaLagi: () => provider.loadAllData(),
              );
            }

            final MusimTanam? musim = provider.musimAktif;
            final List<JadwalGiliran> daftarJadwal = provider.daftarJadwal;
            final JadwalGiliran? jadwalSorotan = _cariJadwalSorotan(
              daftarJadwal,
            );
            final PetakSawah? petakSorotan = jadwalSorotan != null
                ? provider.cariPetakById(jadwalSorotan.petakId)
                : null;

            final bool adaJadwal = daftarJadwal.isNotEmpty;
            final int slotSelesai = daftarJadwal
                .where((j) => j.status == StatusGiliran.selesai)
                .length;
            final double rasioProgres = adaJadwal
                ? slotSelesai / daftarJadwal.length
                : (provider.totalIuranMusim > 0
                      ? provider.totalIuranLunas / provider.totalIuranMusim
                      : 0.0);
            final String labelProgres = adaJadwal
                ? 'Kemajuan Siklus ${SubakLogic.durasiSiklusJam} Jam'
                : 'Pelunasan Iuran Musim Ini';
            final String teksPersen =
                '${(rasioProgres * 100).round()}% Selesai';

            return RefreshIndicator(
              color: SubakColors.forest,
              onRefresh: () => provider.loadAllData(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                children: [
                  // Header editorial + tombol kelola musim & muat ulang
                  EditorialHeader(
                    subjudulAtas: 'Manajemen Subak',
                    judulUtama: 'Giliran Air',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Material(
                          color: SubakColors.surface,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: IconButton(
                            tooltip: 'Muat ulang data',
                            onPressed: () => provider.loadAllData(),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 20,
                              color: SubakColors.forest,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          key: const Key('btn_kelola_musim'),
                          color: SubakColors.forest,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => tampilkanSheetMusimTanam(context),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.eco_outlined,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Musim',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Hero Card Hijau Hutan dengan kontur terasering
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [SubakColors.forest, SubakColors.forestLight],
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      painter: const TerraceHeroPainter(),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.water_drop_outlined,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Musim Tanam Aktif',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: SubakColors.olive,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    adaJadwal
                                        ? '$slotSelesai/${daftarJadwal.length} Slot'
                                        : 'Siap Jadwal',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              musim?.namaMusim ?? 'Belum ada musim',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              jadwalSorotan != null
                                  ? 'Giliran ${jadwalSorotan.status.label.toLowerCase()}: '
                                        '${petakSorotan?.namaPetak ?? 'Petak #${jadwalSorotan.petakId}'} '
                                        '(${SubakLogic.formatDurasi(jadwalSorotan.durasiMenit)})'
                                  : 'Siklus ${SubakLogic.durasiSiklusJam} jam • '
                                        '${provider.petakAktif.length} petak aktif siap dialiri',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 13.5,
                                height: 1.35,
                              ),
                            ),
                            if (jadwalSorotan != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${SubakFormatters.tanggalJam(jadwalSorotan.waktuMulai)} – '
                                        '${SubakFormatters.tanggalJam(jadwalSorotan.waktuSelesai)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Kartu Bento 2 Kolom Berpasangan (Soft Sage + Deep Forest)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: SummaryCard(
                            judul: 'Total Luas Aktif',
                            nilai: SubakFormatters.luasAre(
                              provider.totalLuasAktif,
                            ),
                            subjudul:
                                '${provider.petakAktif.length} dari ${provider.daftarPetak.length} petak',
                            icon: Icons.landscape_outlined,
                            variant: BentoVariant.sage,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SummaryCard(
                            judul: 'Iuran Musim Ini',
                            nilai: SubakFormatters.rupiah(
                              provider.totalIuranMusim,
                            ),
                            subjudul: provider.totalDendaMusim > 0
                                ? 'Denda ${SubakFormatters.rupiah(provider.totalDendaMusim)}'
                                : 'Lunas ${SubakFormatters.rupiah(provider.totalIuranLunas)}',
                            icon: Icons.payments_outlined,
                            variant: BentoVariant.forest,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Kartu Progres & Baris Aksi Cepat Melingkar
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: SubakColors.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SubakProgressBar(
                          label: labelProgres,
                          persenText: teksPersen,
                          value: rasioProgres,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: SubakQuickActionCircle(
                                icon: Icons.add_location_alt_outlined,
                                label: 'Tambah\nPetak',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => const PetakFormScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Expanded(
                              child: SubakQuickActionCircle(
                                icon: Icons.schedule_rounded,
                                label: 'Buat\nJadwal',
                                onTap: () => onPindahTab(2),
                              ),
                            ),
                            Expanded(
                              child: SubakQuickActionCircle(
                                icon: Icons.receipt_long_outlined,
                                label: 'Tagihan\nIuran',
                                onTap: () {
                                  if (provider.daftarPetak.isEmpty) {
                                    onPindahTab(3);
                                    return;
                                  }
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => const IuranFormScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Expanded(
                              child: SubakQuickActionCircle(
                                icon: Icons.warning_amber_rounded,
                                label: 'Catat\nPelanggaran',
                                onTap: () {
                                  if (provider.daftarPetak.isEmpty) {
                                    onPindahTab(3);
                                    return;
                                  }
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const PelanggaranFormScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Panduan awal bila belum ada petak
                  if (provider.daftarPetak.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: SubakColors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mulai Kelola Subak',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: SubakColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Belum ada data petak sawah. Tambahkan petak sawah '
                            'krama subak untuk mulai menghitung giliran air '
                            '72 jam dan iuran proporsional.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: SubakColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SubakPillButton(
                            label: 'Tambah Petak Pertama',
                            icon: Icons.add_rounded,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const PetakFormScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Ringkasan Aturan Bisnis Aktif (Sinkron dengan SubakLogic)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: SubakColors.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: SubakColors.softSage,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.rule_rounded,
                                size: 18,
                                color: SubakColors.forest,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Aturan Subak Aktif',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: SubakColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _barisAturan(
                          'Siklus pengairan',
                          '${SubakLogic.durasiSiklusJam} jam '
                              '(kelipatan ${SubakLogic.intervalPembulatanMenit} mnt)',
                        ),
                        _barisAturan(
                          'Iuran proporsional',
                          '${SubakFormatters.rupiah(SubakLogic.tarifIuranPerSatuan)} '
                              'per ${SubakLogic.satuanLuasIuranAre.toInt()} are',
                        ),
                        _barisAturan(
                          'Denda pelanggaran',
                          '${SubakFormatters.rupiah(SubakLogic.dendaDasarPelanggaran)} '
                              '(ke-1), ${SubakLogic.pengaliDendaPelanggaran}x lipat '
                              'tiap pelanggaran (reset per musim)',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  JadwalGiliran? _cariJadwalSorotan(List<JadwalGiliran> daftar) {
    if (daftar.isEmpty) return null;
    for (final JadwalGiliran item in daftar) {
      if (item.status == StatusGiliran.berjalan) return item;
    }
    for (final JadwalGiliran item in daftar) {
      if (item.status == StatusGiliran.terjadwal) return item;
    }
    return daftar.first;
  }

  Widget _barisAturan(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: SubakColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              style: const TextStyle(
                fontSize: 13,
                color: SubakColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
