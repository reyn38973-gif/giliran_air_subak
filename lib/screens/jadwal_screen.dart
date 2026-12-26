import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jadwal_giliran.dart';
import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../services/subak_repository.dart';
import '../theme/subak_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/organic_components.dart';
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
            if (daftarJadwal.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: EditorialHeader(
                      subjudulAtas: 'Siklus 72 Jam',
                      judulUtama: 'Jadwal Air',
                    ),
                  ),
                  Expanded(
                    child: EmptyStateView(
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
                    ),
                  ),
                ],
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

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              children: [
                EditorialHeader(
                  subjudulAtas: 'Siklus ${SubakLogic.durasiSiklusJam} Jam',
                  judulUtama: 'Jadwal Air',
                  trailing: Material(
                    color: SubakColors.dangerBg,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: 'Reset jadwal siklus',
                      onPressed: _sedangMemproses
                          ? null
                          : () => _konfirmasiReset(context),
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                        color: SubakColors.dangerText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Kartu Ringkasan Siklus 72 Jam (gaya kartu navigasi pada referensi)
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
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: SubakColors.softSage,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.water_drop_outlined,
                              color: SubakColors.forest,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  daftarJadwal.first.kodeSiklus,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: SubakColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${SubakFormatters.tanggalJam(awal)} – '
                                  '${SubakFormatters.tanggalJam(akhir)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SubakColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricKolom(
                              label: 'Total Durasi',
                              nilai: SubakLogic.formatDurasi(totalMenit),
                            ),
                          ),
                          Expanded(
                            child: _MetricKolom(
                              label: 'Slot Selesai',
                              nilai: '$jumlahSelesai / ${daftarJadwal.length}',
                            ),
                          ),
                          Expanded(
                            child: _MetricKolom(
                              label: 'Musim',
                              nilai: provider.musimAktif?.namaMusim ?? '-',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SubakProgressBar(
                        label: 'Progres Pengairan',
                        persenText: '${(progres * 100).round()}% Selesai',
                        value: progres,
                      ),
                      const SizedBox(height: 16),
                      SubakPillButton(
                        key: const Key('btn_generate_jadwal'),
                        label: 'Atur Ulang Siklus 72 Jam',
                        icon: Icons.auto_fix_high_rounded,
                        isLoading: _sedangMemproses,
                        onPressed: _sedangMemproses
                            ? null
                            : () => _mulaiGenerateJadwal(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const Text(
                  'Urutan Hulu ke Hilir',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SubakColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),

                ...daftarJadwal.map((JadwalGiliran slot) {
                  final PetakSawah? petak = provider.cariPetakById(
                    slot.petakId,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SlotJadwalCard(
                      slot: slot,
                      petak: petak,
                      enabled: !_sedangMemproses,
                      onUbahStatus: (StatusGiliran statusBaru) =>
                          _ubahStatusSlot(context, slot, statusBaru),
                    ),
                  );
                }),
              ],
            );
          },
        ),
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
                backgroundColor: SubakColors.dangerText,
                foregroundColor: Colors.white,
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

class _MetricKolom extends StatelessWidget {
  const _MetricKolom({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            color: SubakColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          nilai,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: SubakColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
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
    final (Color bgStatus, Color textStatus) = switch (slot.status) {
      StatusGiliran.terjadwal => (SubakColors.softSage, SubakColors.forest),
      StatusGiliran.berjalan => (SubakColors.forest, Colors.white),
      StatusGiliran.selesai => (SubakColors.successBg, SubakColors.successText),
      StatusGiliran.terlewat => (SubakColors.dangerBg, SubakColors.dangerText),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SubakColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: slot.status == StatusGiliran.berjalan
                      ? SubakColors.forest
                      : SubakColors.softSage,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${slot.urutanSlot}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: slot.status == StatusGiliran.berjalan
                        ? Colors.white
                        : SubakColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      petak?.namaPetak ?? 'Petak #${slot.petakId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SubakColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${petak?.namaPetani ?? '-'} • '
                      '${SubakFormatters.luasAre(slot.luasSaatJadwal)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: SubakColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: SubakColors.softSage,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  SubakLogic.formatDurasi(slot.durasiMenit),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: SubakColors.forest,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 16,
                color: SubakColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${SubakFormatters.tanggalJam(slot.waktuMulai)} – '
                  '${SubakFormatters.tanggalJam(slot.waktuSelesai)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: SubakColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
                child: SubakStatusBadge(
                  label: slot.status.label,
                  backgroundColor: bgStatus,
                  textColor: textStatus,
                  icon: Icons.keyboard_arrow_down_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
