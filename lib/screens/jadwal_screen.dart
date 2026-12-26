import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_giliran.dart';
import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../services/subak_repository.dart';
import '../widgets/formatters.dart';
import '../widgets/state_views.dart';

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({super.key});

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  bool _sedangMemproses = false;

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
              onPressed: _sedangMemproses
                  ? null
                  : () => _konfirmasiReset(context),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('btn_generate_jadwal'),
        heroTag: 'fab_jadwal',
        onPressed: _sedangMemproses
            ? null
            : () => _mulaiGenerateJadwal(context),
        icon: _sedangMemproses
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_fix_high),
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
              onAksi: _sedangMemproses
                  ? null
                  : () => _mulaiGenerateJadwal(context),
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
                          children: [
                            Expanded(
                              child: Text(
                                daftarJadwal.first.kodeSiklus,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                      enabled: !_sedangMemproses,
                      onUbahStatus: (StatusGiliran statusBaru) =>
                          _ubahStatusSlot(context, slot, statusBaru),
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

  Future<void> _ubahStatusSlot(
    BuildContext context,
    JadwalGiliran slot,
    StatusGiliran statusBaru,
  ) async {
    if (_sedangMemproses) return;
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().ubahStatusJadwal(slot, statusBaru);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status slot #${slot.urutanSlot} diubah ke ${statusBaru.label}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memperbarui status: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  Future<void> _mulaiGenerateJadwal(BuildContext context) async {
    if (_sedangMemproses) return;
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
    if (tanggal == null || !mounted || !context.mounted) return;

    final TimeOfDay? jam = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
      helpText: 'Pilih Jam Mulai Aliran',
    );
    if (jam == null || !mounted || !context.mounted) return;

    final DateTime waktuMulai = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      jam.hour,
      jam.minute,
    );

    setState(() => _sedangMemproses = true);
    try {
      final int jumlahSlot = await provider.generateJadwalSiklus(waktuMulai);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              jumlahSlot > 0
                  ? 'Jadwal siklus 72 jam berhasil dibuat ($jumlahSlot slot)'
                  : 'Tidak ada petak aktif untuk dibuatkan jadwal',
            ),
          ),
        );
      }
    } on DuplicateDataException catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on StateError catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal membuat jadwal: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  Future<void> _konfirmasiReset(BuildContext context) async {
    if (_sedangMemproses) return;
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

    if (setuju != true || !mounted || !context.mounted) return;
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().resetJadwalMusimAktif();
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal siklus berhasil direset')),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mereset jadwal: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }
}

class _SlotJadwalCard extends StatelessWidget {
  const _SlotJadwalCard({
    required this.slot,
    required this.petak,
    required this.enabled,
    required this.onUbahStatus,
  });

  final JadwalGiliran slot;
  final PetakSawah? petak;
  final bool enabled;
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${petak?.namaPetani ?? '-'} • '
                        '${SubakFormatters.luasAre(slot.luasSaatJadwal)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(width: 6),
                PopupMenuButton<StatusGiliran>(
                  enabled: enabled,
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
