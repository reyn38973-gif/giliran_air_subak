import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/pelanggaran_air.dart';
import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import '../providers/subak_provider.dart';
import '../theme/subak_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/musim_sheet.dart';
import '../widgets/organic_components.dart';
import '../widgets/state_views.dart';
import '../widgets/summary_card.dart';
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

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: Key(
          _mode == _ModeTabIuran.iuran
              ? 'fab_tambah_iuran'
              : 'fab_tambah_pelanggaran',
        ),
        heroTag: 'fab_iuran_pelanggaran',
        onPressed: _sedangMemproses
            ? null
            : () {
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
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _mode == _ModeTabIuran.iuran ? 'Tambah Iuran' : 'Catat Pelanggaran',
        ),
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

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EditorialHeader(
                        subjudulAtas: 'Keuangan Subak',
                        judulUtama: 'Iuran & Denda',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_mode == _ModeTabIuran.iuran) ...[
                              Material(
                                color: SubakColors.surface,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: IconButton(
                                  tooltip: 'Generate iuran semua petak aktif',
                                  onPressed: _sedangMemproses
                                      ? null
                                      : () => _generateIuranMassal(context),
                                  icon: const Icon(
                                    Icons.playlist_add_check_rounded,
                                    color: SubakColors.forest,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Material(
                              color: SubakColors.softSage,
                              shape: const StadiumBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => tampilkanSheetMusimTanam(context),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.eco_outlined,
                                        size: 16,
                                        color: SubakColors.forest,
                                      ),
                                      const SizedBox(width: 5),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 100,
                                        ),
                                        child: Text(
                                          provider.musimAktif?.namaMusim ?? '-',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: SubakColors.forest,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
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
                      const SizedBox(height: 14),
                      SubakPillToggle<_ModeTabIuran>(
                        firstValue: _ModeTabIuran.iuran,
                        firstLabel:
                            'Tagihan (${provider.daftarTagihan.length})',
                        secondValue: _ModeTabIuran.pelanggaran,
                        secondLabel:
                            'Pelanggaran (${provider.daftarPelanggaran.length})',
                        selectedValue: _mode,
                        onChanged: (_ModeTabIuran val) =>
                            setState(() => _mode = val),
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
      ),
    );
  }

  Widget _buildDaftarIuran(BuildContext context, SubakProvider provider) {
    final List<TagihanIuran> daftar = provider.daftarTagihan;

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

    final double rasioLunas = provider.totalIuranMusim > 0
        ? provider.totalIuranLunas / provider.totalIuranMusim
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        // Bento 2 kolom (Terkumpul vs Tunggakan)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SummaryCard(
                  judul: 'Terkumpul',
                  nilai: SubakFormatters.rupiah(provider.totalIuranLunas),
                  subjudul:
                      'Dari ${SubakFormatters.rupiah(provider.totalIuranMusim)}',
                  icon: Icons.check_circle_outline_rounded,
                  variant: BentoVariant.sage,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  judul: 'Tunggakan',
                  nilai: SubakFormatters.rupiah(provider.totalIuranBelumLunas),
                  subjudul:
                      '${daftar.where((t) => t.statusBayar == StatusBayar.belumLunas).length} belum lunas',
                  icon: Icons.hourglass_bottom_rounded,
                  variant: BentoVariant.forest,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SubakColors.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: SubakProgressBar(
            label: 'Progres Pelunasan Iuran',
            persenText: '${(rasioLunas * 100).round()}% Lunas',
            value: rasioLunas,
          ),
        ),
        const SizedBox(height: 14),
        ...daftar.map((TagihanIuran tagihan) {
          final PetakSawah? petak = provider.cariPetakById(tagihan.petakId);
          final bool lunas = tagihan.statusBayar == StatusBayar.lunas;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SubakColors.surface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              petak?.namaPetak ?? 'Petak #${tagihan.petakId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: SubakColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${petak?.namaPetani ?? '-'} • '
                              '${SubakFormatters.luasAre(tagihan.luasAre)}',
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
                      Text(
                        SubakFormatters.rupiah(tagihan.nominalIuran),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: SubakColors.forest,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_outlined,
                        size: 15,
                        color: SubakColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Jatuh tempo: '
                          '${SubakFormatters.tanggal(tagihan.tanggalJatuhTempo)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: SubakColors.textSecondary,
                          ),
                        ),
                      ),
                      SubakStatusBadge(
                        label: tagihan.statusBayar.label,
                        backgroundColor: lunas
                            ? SubakColors.successBg
                            : SubakColors.warningBg,
                        textColor: lunas
                            ? SubakColors.successText
                            : SubakColors.warningText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SubakSoftPillButton(
                          label: lunas ? 'Batalkan Lunas' : 'Tandai Lunas',
                          trailingIcon: lunas
                              ? Icons.undo_rounded
                              : Icons.check_circle_outline_rounded,
                          onPressed: _sedangMemproses
                              ? null
                              : () => _toggleTagihan(context, tagihan, lunas),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: SubakColors.canvas,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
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
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 19,
                            color: SubakColors.forest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: SubakColors.dangerBg,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                          tooltip: 'Hapus tagihan',
                          onPressed: _sedangMemproses
                              ? null
                              : () => _konfirmasiHapusTagihan(context, tagihan),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: SubakColors.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDaftarPelanggaran(BuildContext context, SubakProvider provider) {
    final List<PelanggaranAir> daftar = provider.daftarPelanggaran;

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

    final int dendaLunas =
        provider.totalDendaMusim - provider.totalDendaBelumLunas;
    final double rasioDenda = provider.totalDendaMusim > 0
        ? dendaLunas / provider.totalDendaMusim
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        // Bento 2 kolom (Total Kasus vs Total Denda)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SummaryCard(
                  judul: 'Total Pelanggaran',
                  nilai: '${daftar.length} Kasus',
                  subjudul:
                      'Belum lunas ${SubakFormatters.rupiah(provider.totalDendaBelumLunas)}',
                  icon: Icons.warning_amber_rounded,
                  variant: BentoVariant.sage,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  judul: 'Total Denda Musim',
                  nilai: SubakFormatters.rupiah(provider.totalDendaMusim),
                  subjudul: 'Reset saat ganti musim',
                  icon: Icons.gavel_rounded,
                  variant: BentoVariant.forest,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SubakColors.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: SubakProgressBar(
            label: 'Progres Pelunasan Denda',
            persenText: '${(rasioDenda * 100).round()}% Lunas',
            value: rasioDenda,
          ),
        ),
        const SizedBox(height: 14),
        ...daftar.map((PelanggaranAir item) {
          final PetakSawah? petak = provider.cariPetakById(item.petakId);
          final bool lunas = item.statusBayar == StatusBayar.lunas;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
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
                      SubakStatusBadge(
                        label: 'Ke-${item.pelanggaranKe}',
                        backgroundColor: SubakColors.dangerBg,
                        textColor: SubakColors.dangerText,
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
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: SubakColors.textPrimary,
                              ),
                            ),
                            Text(
                              petak?.namaPetani ?? '-',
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
                      Text(
                        SubakFormatters.rupiah(item.nominalDenda),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: SubakColors.dangerText,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.jenisPelanggaran,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: SubakColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tanggal: '
                          '${SubakFormatters.tanggal(item.tanggalPelanggaran)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SubakColors.textSecondary,
                          ),
                        ),
                      ),
                      SubakStatusBadge(
                        label: item.statusBayar.label,
                        backgroundColor: lunas
                            ? SubakColors.successBg
                            : SubakColors.warningBg,
                        textColor: lunas
                            ? SubakColors.successText
                            : SubakColors.warningText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SubakSoftPillButton(
                          label: lunas ? 'Batalkan Lunas' : 'Tandai Lunas',
                          trailingIcon: lunas
                              ? Icons.undo_rounded
                              : Icons.check_circle_outline_rounded,
                          onPressed: _sedangMemproses
                              ? null
                              : () => _togglePelanggaran(context, item, lunas),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: SubakColors.dangerBg,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                          tooltip: 'Hapus pelanggaran',
                          onPressed: _sedangMemproses
                              ? null
                              : () =>
                                    _konfirmasiHapusPelanggaran(context, item),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: SubakColors.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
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
