import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_giliran.dart';
import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../widgets/formatters.dart';
import '../widgets/state_views.dart';

class JadwalScreen extends StatelessWidget {
  const JadwalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final List<JadwalGiliran> daftarJadwal = provider.daftarJadwal;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Giliran 72 Jam'),
        actions: [
          if (daftarJadwal.isNotEmpty)
            IconButton(
              tooltip: 'Reset jadwal siklus',
              onPressed: () => _konfirmasiReset(context),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('btn_generate_jadwal'),
        heroTag: 'fab_jadwal',
        onPressed: () => _mulaiGenerateJadwal(context),
        icon: const Icon(Icons.auto_fix_high),
        label: Text(
          daftarJadwal.isEmpty ? 'Buat Siklus 72 Jam' : 'Generate Ulang',
        ),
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
          if (daftarJadwal.isEmpty) {
            return EmptyStateView(
              icon: Icons.schedule_outlined,
              judul: 'Belum Ada Jadwal Siklus 72 Jam',
              deskripsi:
                  'Jadwal otomatis membagi ${SubakLogic.durasiSiklusJam} jam '
                  'secara proporsional (pembulatan '
                  '${SubakLogic.intervalPembulatanMenit} menit) untuk seluruh '
                  'petak aktif dari hulu ke hilir.',
              labelAksi: 'Buat Siklus 72 Jam',
              onAksi: () => _mulaiGenerateJadwal(context),
            );
          }

          final int jumlahSelesai = daftarJadwal
              .where((j) => j.status == StatusGiliran.selesai)
              .length;
          final double progres = jumlahSelesai / daftarJadwal.length;
          final DateTime awal = daftarJadwal.first.waktuMulai;
          final DateTime akhir = daftarJadwal.last.waktuSelesai;
          final int totalMenit = daftarJadwal.fold<int>(
            0,
            (sum, item) => sum + item.durasiMenit,
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Card(
                  elevation: 0,
                  color: scheme.primaryContainer.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              daftarJadwal.first.kodeSiklus,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Total ${SubakLogic.formatDurasi(totalMenit)}',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: scheme.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${SubakFormatters.tanggalJam(awal)} – '
                          '${SubakFormatters.tanggalJam(akhir)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: progres,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$jumlahSelesai dari ${daftarJadwal.length} slot selesai '
                          '(${provider.musimAktif?.namaMusim ?? '-'})',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: daftarJadwal.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    final JadwalGiliran slot = daftarJadwal[index];
                    final PetakSawah? petak = provider.cariPetakById(
                      slot.petakId,
                    );
                    return _SlotJadwalCard(
                      slot: slot,
                      petak: petak,
                      onUbahStatus: (StatusGiliran statusBaru) async {
                        await context.read<SubakProvider>().ubahStatusJadwal(
                          slot,
                          statusBaru,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Status slot #${slot.urutanSlot} diubah ke '
                                '${statusBaru.label}',
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _mulaiGenerateJadwal(BuildContext context) async {
    final SubakProvider provider = context.read<SubakProvider>();
    if (provider.petakAktif.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tambahkan minimal 1 petak sawah aktif terlebih dahulu',
          ),
        ),
      );
      return;
    }

    final DateTime now = DateTime.now();
    final DateTime? tanggal = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Pilih Tanggal Mulai Siklus 72 Jam',
    );
    if (tanggal == null || !context.mounted) return;

    final TimeOfDay? jam = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
      helpText: 'Pilih Jam Mulai Aliran',
    );
    if (jam == null || !context.mounted) return;

    final DateTime waktuMulai = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      jam.hour,
      jam.minute,
    );

    final int jumlahSlot = await provider.generateJadwalSiklus(waktuMulai);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Jadwal siklus 72 jam berhasil dibuat ($jumlahSlot slot)',
          ),
        ),
      );
    }
  }

  Future<void> _konfirmasiReset(BuildContext context) async {
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Reset Jadwal Siklus?'),
          content: const Text(
            'Seluruh slot jadwal pada musim tanam aktif akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (setuju == true && context.mounted) {
      await context.read<SubakProvider>().resetJadwalMusimAktif();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal siklus berhasil direset')),
        );
      }
    }
  }
}

class _SlotJadwalCard extends StatelessWidget {
  const _SlotJadwalCard({
    required this.slot,
    required this.petak,
    required this.onUbahStatus,
  });

  final JadwalGiliran slot;
  final PetakSawah? petak;
  final ValueChanged<StatusGiliran> onUbahStatus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color warnaStatus = switch (slot.status) {
      StatusGiliran.terjadwal => scheme.secondary,
      StatusGiliran.berjalan => scheme.primary,
      StatusGiliran.selesai => Colors.green.shade700,
      StatusGiliran.terlewat => scheme.error,
    };

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: warnaStatus.withValues(alpha: 0.15),
                  foregroundColor: warnaStatus,
                  child: Text(
                    '${slot.urutanSlot}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        petak?.namaPetak ?? 'Petak #${slot.petakId}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${petak?.namaPetani ?? '-'} • '
                        '${SubakFormatters.luasAre(slot.luasSaatJadwal)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    SubakLogic.formatDurasi(slot.durasiMenit),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${SubakFormatters.tanggalJam(slot.waktuMulai)} – '
                    '${SubakFormatters.tanggalJam(slot.waktuSelesai)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                PopupMenuButton<StatusGiliran>(
                  tooltip: 'Ubah status giliran',
                  onSelected: onUbahStatus,
                  itemBuilder: (_) => StatusGiliran.values
                      .map(
                        (s) => PopupMenuItem<StatusGiliran>(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  child: Chip(
                    label: Text(
                      slot.status.label,
                      style: TextStyle(color: warnaStatus),
                    ),
                    side: BorderSide(color: warnaStatus),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
