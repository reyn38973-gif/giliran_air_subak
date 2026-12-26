import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import '../providers/subak_provider.dart';
import '../widgets/formatters.dart';
import '../widgets/musim_sheet.dart';
import '../widgets/state_views.dart';
import 'iuran_form_screen.dart';
import 'pelanggaran_form_screen.dart';

enum _ModeTabIuran { iuran, pelanggaran }

class IuranPelanggaranScreen extends StatefulWidget {
  const IuranPelanggaranScreen({super.key});

  @override
  State<IuranPelanggaranScreen> createState() => _IuranPelanggaranScreenState();
}

class _IuranPelanggaranScreenState extends State<IuranPelanggaranScreen> {
  _ModeTabIuran _mode = _ModeTabIuran.iuran;
  bool _sedangMemproses = false;

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Iuran & Denda Subak'),
        actions: [
          if (_mode == _ModeTabIuran.iuran)
            IconButton(
              tooltip: 'Generate iuran semua petak aktif',
              onPressed: _sedangMemproses
                  ? null
                  : () => _generateIuranMassal(context),
              icon: const Icon(Icons.playlist_add_check),
            ),
          IconButton(
            tooltip: 'Ganti Musim Tanam',
            onPressed: () => tampilkanSheetMusimTanam(context),
            icon: const Icon(Icons.eco_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: Key(
          _mode == _ModeTabIuran.iuran
              ? 'fab_tambah_iuran'
              : 'fab_tambah_pelanggaran',
        ),
        heroTag: 'fab_iuran_pelanggaran',
        onPressed: () {
          if (provider.daftarPetak.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tambahkan petak sawah terlebih dahulu'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _mode == _ModeTabIuran.iuran
                  ? const IuranFormScreen()
                  : const PelanggaranFormScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: Text(
          _mode == _ModeTabIuran.iuran ? 'Tambah Iuran' : 'Catat Pelanggaran',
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

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.eco, size: 18, color: scheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Musim: ${provider.musimAktif?.namaMusim ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton(
                          onPressed: () => tampilkanSheetMusimTanam(context),
                          child: const Text('Ganti Musim'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<_ModeTabIuran>(
                        segments: [
                          ButtonSegment<_ModeTabIuran>(
                            value: _ModeTabIuran.iuran,
                            icon: const Icon(Icons.payments_outlined),
                            label: Text(
                              'Iuran (${provider.daftarTagihan.length})',
                            ),
                          ),
                          ButtonSegment<_ModeTabIuran>(
                            value: _ModeTabIuran.pelanggaran,
                            icon: const Icon(Icons.warning_amber_outlined),
                            label: Text(
                              'Pelanggaran (${provider.daftarPelanggaran.length})',
                            ),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (Set<_ModeTabIuran> selected) {
                          setState(() => _mode = selected.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _mode == _ModeTabIuran.iuran
                    ? _buildDaftarIuran(context, provider)
                    : _buildDaftarPelanggaran(context, provider),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDaftarIuran(BuildContext context, SubakProvider provider) {
    final List<TagihanIuran> daftar = provider.daftarTagihan;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (daftar.isEmpty) {
      return EmptyStateView(
        icon: Icons.payments_outlined,
        judul: 'Belum Ada Tagihan Iuran',
        deskripsi:
            'Buat tagihan iuran proporsional Rp15.000 per 10 are untuk '
            'seluruh petak aktif pada musim tanam ini.',
        labelAksi: 'Generate Iuran Musim Ini',
        onAksi: () => _generateIuranMassal(context),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Total Iuran',
                  nilai: SubakFormatters.rupiah(provider.totalIuranMusim),
                  warna: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Belum Lunas',
                  nilai: SubakFormatters.rupiah(provider.totalIuranBelumLunas),
                  warna: scheme.error,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: daftar.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final TagihanIuran tagihan = daftar[index];
              final PetakSawah? petak = provider.cariPetakById(tagihan.petakId);
              final bool lunas = tagihan.statusBayar == StatusBayar.lunas;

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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  petak?.namaPetak ??
                                      'Petak #${tagihan.petakId}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${petak?.namaPetani ?? '-'} • '
                                  '${SubakFormatters.luasAre(tagihan.luasAre)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            SubakFormatters.rupiah(tagihan.nominalIuran),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Jatuh tempo: '
                              '${SubakFormatters.tanggal(tagihan.tanggalJatuhTempo)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          Chip(
                            label: Text(tagihan.statusBayar.label),
                            backgroundColor: lunas
                                ? Colors.green.withValues(alpha: 0.15)
                                : scheme.errorContainer.withValues(alpha: 0.5),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: _sedangMemproses
                                ? null
                                : () => _toggleTagihan(context, tagihan, lunas),
                            icon: Icon(
                              lunas ? Icons.undo : Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: Text(lunas ? 'Batalkan' : 'Tandai Lunas'),
                          ),
                          IconButton(
                            tooltip: 'Ubah tagihan',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      IuranFormScreen(tagihan: tagihan),
                                ),
                              );
                            },
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Hapus tagihan',
                            onPressed: () =>
                                _konfirmasiHapusTagihan(context, tagihan),
                            icon: Icon(
                              Icons.delete_outline,
                              color: scheme.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDaftarPelanggaran(BuildContext context, SubakProvider provider) {
    final List<PelanggaranAir> daftar = provider.daftarPelanggaran;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (daftar.isEmpty) {
      return EmptyStateView(
        icon: Icons.verified_user_outlined,
        judul: 'Belum Ada Pelanggaran Air',
        deskripsi:
            'Pelanggaran ke-1 dikenakan denda Rp50.000, lalu 2x lipat untuk '
            'pelanggaran berikutnya dalam musim ini (ke-3 = Rp200.000). '
            'Hitungan otomatis reset saat ganti Musim Tanam.',
        labelAksi: 'Catat Pelanggaran',
        onAksi: () {
          if (provider.daftarPetak.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tambahkan petak sawah terlebih dahulu'),
              ),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const PelanggaranFormScreen(),
            ),
          );
        },
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Total Denda Musim',
                  nilai: SubakFormatters.rupiah(provider.totalDendaMusim),
                  warna: scheme.error,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Denda Belum Lunas',
                  nilai: SubakFormatters.rupiah(provider.totalDendaBelumLunas),
                  warna: scheme.tertiary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: daftar.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final PelanggaranAir item = daftar[index];
              final PetakSawah? petak = provider.cariPetakById(item.petakId);
              final bool lunas = item.statusBayar == StatusBayar.lunas;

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
                          Chip(
                            label: Text(
                              'Ke-${item.pelanggaranKe}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: scheme.onErrorContainer,
                              ),
                            ),
                            backgroundColor: scheme.errorContainer,
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  petak?.namaPetak ?? 'Petak #${item.petakId}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  petak?.namaPetani ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            SubakFormatters.rupiah(item.nominalDenda),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.error,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(item.jenisPelanggaran),
                      const SizedBox(height: 4),
                      Text(
                        'Tanggal: '
                        '${SubakFormatters.tanggal(item.tanggalPelanggaran)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: _sedangMemproses
                                ? null
                                : () =>
                                      _togglePelanggaran(context, item, lunas),
                            icon: Icon(
                              lunas ? Icons.undo : Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: Text(lunas ? 'Batalkan' : 'Tandai Lunas'),
                          ),
                          IconButton(
                            tooltip: 'Hapus pelanggaran',
                            onPressed: () =>
                                _konfirmasiHapusPelanggaran(context, item),
                            icon: Icon(
                              Icons.delete_outline,
                              color: scheme.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _toggleTagihan(
    BuildContext context,
    TagihanIuran tagihan,
    bool lunas,
  ) async {
    if (_sedangMemproses) return;
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().toggleLunasTagihan(tagihan);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lunas ? 'Status diubah ke Belum Lunas' : 'Tagihan ditandai Lunas',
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

  Future<void> _togglePelanggaran(
    BuildContext context,
    PelanggaranAir item,
    bool lunas,
  ) async {
    if (_sedangMemproses) return;
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().toggleLunasPelanggaran(item);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lunas ? 'Denda diubah ke Belum Lunas' : 'Denda ditandai Lunas',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memperbarui denda: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  Future<void> _generateIuranMassal(BuildContext context) async {
    if (_sedangMemproses) return;
    final SubakProvider provider = context.read<SubakProvider>();
    if (provider.petakAktif.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan petak sawah aktif terlebih dahulu'),
        ),
      );
      return;
    }

    final DateTime? jatuhTempo = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Pilih Tanggal Jatuh Tempo Iuran',
    );
    if (jatuhTempo == null || !mounted || !context.mounted) return;

    setState(() => _sedangMemproses = true);
    try {
      final ({int dibuat, int dilewati}) hasil = await provider
          .generateTagihanMassal(jatuhTempo);
      if (mounted && context.mounted) {
        final String pesan;
        if (hasil.dibuat > 0 && hasil.dilewati > 0) {
          pesan =
              '${hasil.dibuat} tagihan dibuat, ${hasil.dilewati} dilewati (sudah ada)';
        } else if (hasil.dibuat > 0) {
          pesan = '${hasil.dibuat} tagihan iuran berhasil dibuat';
        } else {
          pesan =
              'Semua ${hasil.dilewati} petak aktif sudah memiliki tagihan di musim ini';
        }
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesan)));
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal generate tagihan: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  Future<void> _konfirmasiHapusTagihan(
    BuildContext context,
    TagihanIuran tagihan,
  ) async {
    if (_sedangMemproses) return;
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Tagihan Iuran?'),
          content: const Text('Data tagihan ini akan dihapus permanen.'),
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

    if (setuju != true || tagihan.id == null || !mounted || !context.mounted) {
      return;
    }
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().hapusTagihan(tagihan.id!);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tagihan iuran berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus tagihan: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  Future<void> _konfirmasiHapusPelanggaran(
    BuildContext context,
    PelanggaranAir item,
  ) async {
    if (_sedangMemproses) return;
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Catatan Pelanggaran?'),
          content: Text(
            'Pelanggaran ke-${item.pelanggaranKe} '
            '(${SubakFormatters.rupiah(item.nominalDenda)}) akan dihapus '
            'dan urutan pelanggaran tersisa akan disesuaikan otomatis.',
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

    if (setuju != true || item.id == null || !mounted || !context.mounted) {
      return;
    }
    setState(() => _sedangMemproses = true);
    try {
      await context.read<SubakProvider>().hapusPelanggaran(item.id!);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan pelanggaran berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus pelanggaran: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final String label;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            nilai,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold, color: warna),
          ),
        ],
      ),
    );
  }
}
