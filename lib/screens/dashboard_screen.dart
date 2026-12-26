import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_giliran.dart';
import '../models/musim_tanam.dart';
import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../widgets/formatters.dart';
import '../widgets/musim_sheet.dart';
import '../widgets/state_views.dart';
import '../widgets/summary_card.dart';
import 'petak_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onPindahTab});

  final ValueChanged<int> onPindahTab;

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Giliran Air Subak'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: () => provider.loadAllData(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Builder(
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
          final JadwalGiliran? jadwalSorotan = _cariJadwalSorotan(
            provider.daftarJadwal,
          );
          final PetakSawah? petakSorotan = jadwalSorotan != null
              ? provider.cariPetakById(jadwalSorotan.petakId)
              : null;

          return RefreshIndicator(
            onRefresh: () => provider.loadAllData(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Banner Musim Tanam Aktif
                Card(
                  elevation: 0,
                  color: scheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: scheme.primary,
                          foregroundColor: scheme.onPrimary,
                          child: const Icon(Icons.eco),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Musim Tanam Aktif',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: scheme.onPrimaryContainer,
                                    ),
                              ),
                              Text(
                                musim?.namaMusim ?? 'Belum ada musim',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: scheme.onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          key: const Key('btn_kelola_musim'),
                          onPressed: () => tampilkanSheetMusimTanam(context),
                          child: const Text('Ganti'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Ringkasan 2x2
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.45,
                  children: [
                    SummaryCard(
                      judul: 'Petak Aktif',
                      nilai: '${provider.petakAktif.length}',
                      subjudul: 'Dari ${provider.daftarPetak.length} petak',
                      icon: Icons.grass,
                    ),
                    SummaryCard(
                      judul: 'Total Luas',
                      nilai: SubakFormatters.luasAre(provider.totalLuasAktif),
                      subjudul: 'Siklus ${SubakLogic.durasiSiklusJam} jam',
                      icon: Icons.landscape,
                    ),
                    SummaryCard(
                      judul: 'Iuran Musim Ini',
                      nilai: SubakFormatters.rupiah(provider.totalIuranMusim),
                      subjudul:
                          'Lunas ${SubakFormatters.rupiah(provider.totalIuranLunas)}',
                      icon: Icons.payments,
                    ),
                    SummaryCard(
                      judul: 'Denda Pelanggaran',
                      nilai: SubakFormatters.rupiah(provider.totalDendaMusim),
                      subjudul: '${provider.daftarPelanggaran.length} kasus',
                      icon: Icons.warning_amber_rounded,
                      warnaAksen: scheme.error,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Panduan jika belum ada petak
                if (provider.daftarPetak.isEmpty)
                  Card(
                    elevation: 0,
                    color: scheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mulai Kelola Subak',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Belum ada data petak sawah. Tambahkan petak sawah '
                            'krama subak terlebih dahulu untuk menghitung '
                            'giliran air 72 jam dan iuran proporsional.',
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const PetakFormScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Petak Pertama'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Kartu Giliran Air Sorotan
                  Card(
                    elevation: 0,
                    color: scheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.water_drop, color: scheme.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Giliran Air Berjalan / Berikutnya',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              TextButton(
                                onPressed: () => onPindahTab(2),
                                child: const Text('Lihat Jadwal'),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (jadwalSorotan == null)
                            const Text(
                              'Belum ada jadwal siklus 72 jam pada musim ini. '
                              'Buka tab Jadwal untuk generate siklus otomatis.',
                            )
                          else ...[
                            Text(
                              '${petakSorotan?.namaPetak ?? 'Petak #${jadwalSorotan.petakId}'} '
                              '• ${petakSorotan?.namaPetani ?? '-'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${SubakFormatters.tanggalJam(jadwalSorotan.waktuMulai)} – '
                              '${SubakFormatters.tanggalJam(jadwalSorotan.waktuSelesai)} '
                              '(${SubakLogic.formatDurasi(jadwalSorotan.durasiMenit)})',
                            ),
                            const SizedBox(height: 8),
                            Chip(
                              label: Text(jadwalSorotan.status.label),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Aksi Cepat
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const PetakFormScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_location_alt_outlined),
                        label: const Text('Tambah Petak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => onPindahTab(2),
                        icon: const Icon(Icons.schedule),
                        label: const Text('Siklus 72 Jam'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Kartu Aturan Bisnis Aktif (Sinkron dengan SubakLogic)
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aturan Subak Aktif',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        _barisAturan(
                          'Siklus pengairan',
                          '${SubakLogic.durasiSiklusJam} jam '
                              '(pembulatan ${SubakLogic.intervalPembulatanMenit} mnt)',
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
                              'per pelanggaran (reset tiap musim)',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(': $nilai')),
        ],
      ),
    );
  }
}
