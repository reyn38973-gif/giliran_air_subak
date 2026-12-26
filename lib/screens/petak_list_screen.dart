import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../widgets/formatters.dart';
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
      appBar: AppBar(title: const Text('Daftar Petak Sawah')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_tambah_petak'),
        heroTag: 'fab_petak',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const PetakFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Petak'),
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
          if (provider.daftarPetak.isEmpty) {
            return EmptyStateView(
              icon: Icons.grass_outlined,
              judul: 'Belum Ada Petak Sawah',
              deskripsi:
                  'Tambahkan petak sawah krama subak untuk mulai mengatur '
                  'giliran air 72 jam dan iuran proporsional.',
              labelAksi: 'Tambah Petak',
              onAksi: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const PetakFormScreen(),
                  ),
                );
              },
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _cariController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari petani, petak, atau tempek...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _cariController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.clear),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          ChoiceChip(
                            label: Text(
                              'Semua (${provider.daftarPetak.length})',
                            ),
                            selected: _filter == _FilterPetak.semua,
                            onSelected: (_) =>
                                setState(() => _filter = _FilterPetak.semua),
                          ),
                          ChoiceChip(
                            label: Text(
                              'Aktif (${provider.petakAktif.length})',
                            ),
                            selected: _filter == _FilterPetak.aktif,
                            onSelected: (_) =>
                                setState(() => _filter = _FilterPetak.aktif),
                          ),
                          ChoiceChip(
                            label: const Text('Nonaktif'),
                            selected: _filter == _FilterPetak.nonaktif,
                            onSelected: (_) =>
                                setState(() => _filter = _FilterPetak.nonaktif),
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
                        icon: Icons.search_off,
                        judul: 'Petak Tidak Ditemukan',
                        deskripsi:
                            'Ubah kata kunci pencarian atau filter status.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: daftarTampil.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (BuildContext context, int index) {
                          final PetakSawah petak = daftarTampil[index];
                          final int estimasiMenit = provider
                              .estimasiDurasiPetak(petak);
                          final int estimasiIuran = SubakLogic.hitungIuranPokok(
                            petak.luasAre,
                          );

                          return _PetakCard(
                            petak: petak,
                            estimasiMenit: estimasiMenit,
                            estimasiIuran: estimasiIuran,
                            onEdit: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PetakFormScreen(petak: petak),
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
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: petak.isAktif
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    child: Text(
                      '#${petak.urutanGiliran}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: petak.isAktif
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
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
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${petak.namaPetani} • ${petak.blokTempek}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah petak',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Hapus petak',
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    avatar: const Icon(Icons.landscape, size: 16),
                    label: Text(SubakFormatters.luasAre(petak.luasAre)),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    avatar: const Icon(Icons.payments_outlined, size: 16),
                    label: Text(SubakFormatters.rupiah(estimasiIuran)),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (petak.isAktif && estimasiMenit > 0)
                    Chip(
                      avatar: const Icon(Icons.schedule, size: 16),
                      label: Text(
                        'Est. ${SubakLogic.formatDurasi(estimasiMenit)}',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (!petak.isAktif)
                    Chip(
                      label: const Text('Nonaktif'),
                      backgroundColor: scheme.surfaceContainerHighest,
                      visualDensity: VisualDensity.compact,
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
