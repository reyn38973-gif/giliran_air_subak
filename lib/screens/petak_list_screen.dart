import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../theme/subak_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/organic_components.dart';
import '../widgets/state_views.dart';
import 'petak_form_screen.dart';

enum _FilterPetak { semua, aktif, nonaktif }

class PetakListScreen extends StatefulWidget {
  const PetakListScreen({super.key});

  @override
  State<PetakListScreen> createState() => _PetakListScreenState();
}

class _PetakListScreenState extends State<PetakListScreen> {
  final TextEditingController _cariController = TextEditingController();
  _FilterPetak _filter = _FilterPetak.semua;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final String query = _cariController.text.trim().toLowerCase();

    final List<PetakSawah> daftarTampil = provider.daftarPetak.where((petak) {
      final bool cocokFilter = switch (_filter) {
        _FilterPetak.semua => true,
        _FilterPetak.aktif => petak.isAktif,
        _FilterPetak.nonaktif => !petak.isAktif,
      };
      if (!cocokFilter) return false;
      if (query.isEmpty) return true;
      return petak.namaPetani.toLowerCase().contains(query) ||
          petak.namaPetak.toLowerCase().contains(query) ||
          petak.blokTempek.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_tambah_petak'),
        heroTag: 'fab_petak',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const PetakFormScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Petak'),
      ),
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
            if (provider.daftarPetak.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: EditorialHeader(
                      subjudulAtas: 'Krama & Lahan',
                      judulUtama: 'Petak Sawah',
                    ),
                  ),
                  Expanded(
                    child: EmptyStateView(
                      icon: Icons.grass_outlined,
                      judul: 'Belum Ada Petak Sawah',
                      deskripsi:
                          'Tambahkan petak sawah krama subak untuk mulai '
                          'mengatur giliran air 72 jam dan iuran proporsional.',
                      labelAksi: 'Tambah Petak',
                      onAksi: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const PetakFormScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EditorialHeader(
                        subjudulAtas: 'Krama & Lahan',
                        judulUtama: 'Petak Sawah',
                        trailing: SubakStatusBadge(
                          label: '${provider.petakAktif.length} Aktif',
                          backgroundColor: SubakColors.softSage,
                          textColor: SubakColors.forest,
                          icon: Icons.grass_outlined,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _cariController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari petani, petak, atau tempek...',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: SubakColors.textSecondary,
                          ),
                          suffixIcon: query.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _cariController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                )
                              : null,
                          filled: true,
                          fillColor: SubakColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                              color: SubakColors.forest,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            SubakFilterPill(
                              label: 'Semua (${provider.daftarPetak.length})',
                              selected: _filter == _FilterPetak.semua,
                              onTap: () =>
                                  setState(() => _filter = _FilterPetak.semua),
                            ),
                            const SizedBox(width: 8),
                            SubakFilterPill(
                              label: 'Aktif (${provider.petakAktif.length})',
                              selected: _filter == _FilterPetak.aktif,
                              onTap: () =>
                                  setState(() => _filter = _FilterPetak.aktif),
                            ),
                            const SizedBox(width: 8),
                            SubakFilterPill(
                              label: 'Nonaktif',
                              selected: _filter == _FilterPetak.nonaktif,
                              onTap: () => setState(
                                () => _filter = _FilterPetak.nonaktif,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: daftarTampil.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.search_off_rounded,
                          judul: 'Petak Tidak Ditemukan',
                          deskripsi:
                              'Ubah kata kunci pencarian atau filter status.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                          itemCount: daftarTampil.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            final PetakSawah petak = daftarTampil[index];
                            final int estimasiMenit = provider
                                .estimasiDurasiPetak(petak);
                            final int estimasiIuran =
                                SubakLogic.hitungIuranPokok(petak.luasAre);

                            return _PetakCard(
                              petak: petak,
                              estimasiMenit: estimasiMenit,
                              estimasiIuran: estimasiIuran,
                              onEdit: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        PetakFormScreen(petak: petak),
                                  ),
                                );
                              },
                              onDelete: () => _konfirmasiHapus(context, petak),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _konfirmasiHapus(BuildContext context, PetakSawah petak) async {
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Petak Sawah?'),
          content: Text(
            'Petak "${petak.namaPetak}" milik ${petak.namaPetani} beserta '
            'jadwal, tagihan, dan pelanggaran terkait akan ikut dihapus.',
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
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (setuju == true && petak.id != null && mounted && context.mounted) {
      try {
        await context.read<SubakProvider>().hapusPetak(petak.id!);
        if (mounted && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Petak "${petak.namaPetak}" berhasil dihapus'),
            ),
          );
        }
      } catch (e) {
        if (mounted && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Gagal menghapus petak: $e')));
        }
      }
    }
  }
}

class _PetakCard extends StatelessWidget {
  const _PetakCard({
    required this.petak,
    required this.estimasiMenit,
    required this.estimasiIuran,
    required this.onEdit,
    required this.onDelete,
  });

  final PetakSawah petak;
  final int estimasiMenit;
  final int estimasiIuran;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SubakColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Blok atas: nomor urut + nama petak + status badge
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: petak.isAktif
                          ? SubakColors.forest
                          : SubakColors.softSage,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '#${petak.urutanGiliran}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: petak.isAktif
                            ? Colors.white
                            : SubakColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          petak.namaPetak,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: SubakColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${petak.namaPetani} • ${petak.blokTempek}',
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
                  SubakStatusBadge(
                    label: petak.isAktif ? 'Aktif' : 'Nonaktif',
                    backgroundColor: petak.isAktif
                        ? SubakColors.successBg
                        : SubakColors.canvas,
                    textColor: petak.isAktif
                        ? SubakColors.successText
                        : SubakColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Bagian info 3 kolom ringkas (Luas | Estimasi Air | Iuran/Musim)
              Row(
                children: [
                  Expanded(
                    child: _InfoKolom(
                      label: 'Luas',
                      nilai: SubakFormatters.luasAre(petak.luasAre),
                    ),
                  ),
                  Expanded(
                    child: _InfoKolom(
                      label: 'Estimasi Air',
                      nilai: (petak.isAktif && estimasiMenit > 0)
                          ? SubakLogic.formatDurasi(estimasiMenit)
                          : '-',
                    ),
                  ),
                  Expanded(
                    child: _InfoKolom(
                      label: 'Iuran/Musim',
                      nilai: SubakFormatters.rupiah(estimasiIuran),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tombol aksi pill lembut + tombol hapus melingkar
              Row(
                children: [
                  Expanded(
                    child: SubakSoftPillButton(
                      label: 'Ubah Detail',
                      onPressed: onEdit,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: SubakColors.dangerBg,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: 'Hapus petak',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: SubakColors.dangerText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoKolom extends StatelessWidget {
  const _InfoKolom({required this.label, required this.nilai});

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
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: SubakColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
