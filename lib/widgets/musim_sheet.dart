import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/musim_tanam.dart';
import '../providers/subak_provider.dart';
import '../services/subak_repository.dart';
import '../theme/subak_theme.dart';
import 'formatters.dart';
import 'organic_components.dart';

Future<void> tampilkanSheetMusimTanam(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) {
      return const _MusimTanamSheet();
    },
  );
}

class _MusimTanamSheet extends StatefulWidget {
  const _MusimTanamSheet();

  @override
  State<_MusimTanamSheet> createState() => _MusimTanamSheetState();
}

class _MusimTanamSheetState extends State<_MusimTanamSheet> {
  bool _sedangProses = false;

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final List<MusimTanam> daftarMusim = provider.daftarMusim;
    final int? aktifId = provider.musimAktif?.id;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kelola Musim Tanam',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: SubakColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('btn_tambah_musim_baru'),
                  onPressed: _sedangProses
                      ? null
                      : () => _tampilkanDialogTambahMusim(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Musim Baru'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Mengganti atau menambah musim tanam baru otomatis mereset '
              'hitungan pelanggaran ke-1 (Rp50.000) untuk musim tersebut.',
              style: TextStyle(
                fontSize: 12.5,
                color: SubakColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: daftarMusim.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int index) {
                  final MusimTanam musim = daftarMusim[index];
                  final bool isSelected = musim.id == aktifId;
                  return Material(
                    color: isSelected
                        ? SubakColors.softSage
                        : SubakColors.canvas,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _sedangProses
                          ? null
                          : () => _pilihMusim(context, musim, isSelected),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isSelected
                                  ? SubakColors.forest
                                  : SubakColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    musim.namaMusim,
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
                                    'Mulai ${SubakFormatters.tanggal(musim.tanggalMulai)}'
                                    '${musim.catatan != null ? ' • ${musim.catatan}' : ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SubakColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const SubakStatusBadge(
                                label: 'Aktif',
                                backgroundColor: SubakColors.forest,
                                textColor: Colors.white,
                              ),
                            if (daftarMusim.length > 1) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Hapus musim tanam',
                                onPressed: _sedangProses
                                    ? null
                                    : () =>
                                          _konfirmasiHapusMusim(context, musim),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: SubakColors.dangerText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pilihMusim(
    BuildContext context,
    MusimTanam musim,
    bool isSelected,
  ) async {
    if (musim.id == null || isSelected || _sedangProses) return;
    setState(() => _sedangProses = true);
    try {
      await context.read<SubakProvider>().pilihMusimAktif(musim.id!);
      if (mounted && context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Musim aktif diubah ke ${musim.namaMusim}')),
        );
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mengganti musim: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  Future<void> _konfirmasiHapusMusim(
    BuildContext context,
    MusimTanam musim,
  ) async {
    if (musim.id == null || _sedangProses) return;
    final bool? setuju = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Musim Tanam?'),
          content: Text(
            'Musim "${musim.namaMusim}" beserta jadwal, iuran, dan pelanggaran '
            'di musim tersebut akan dihapus permanen.'
            '${musim.isAktif ? ' Musim aktif akan otomatis dipindahkan ke musim lain.' : ''}',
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

    if (setuju != true || !mounted || !context.mounted) return;
    setState(() => _sedangProses = true);
    try {
      await context.read<SubakProvider>().hapusMusimTanam(musim.id!);
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Musim "${musim.namaMusim}" berhasil dihapus'),
          ),
        );
      }
    } on MusimAktifException catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menghapus musim: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  Future<void> _tampilkanDialogTambahMusim(BuildContext context) async {
    final SubakProvider provider = context.read<SubakProvider>();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final TextEditingController namaController = TextEditingController();
    final TextEditingController catatanController = TextEditingController();
    DateTime tanggalMulai = DateTime.now();

    final bool? simpan = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Tambah Musim Tanam Baru'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        key: const Key('field_nama_musim'),
                        controller: namaController,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          labelText: 'Nama Musim Tanam',
                          hintText: 'Contoh: MT II 2026 (Gadu)',
                          counterText: '',
                        ),
                        validator: (String? value) {
                          final String bersih = value?.trim() ?? '';
                          if (bersih.isEmpty) {
                            return 'Nama musim tanam wajib diisi';
                          }
                          if (provider.isNamaMusimDipakai(bersih)) {
                            return 'Nama musim tanam "$bersih" sudah ada';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Material(
                        color: SubakColors.canvas,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          title: const Text(
                            'Tanggal Mulai',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(SubakFormatters.tanggal(tanggalMulai)),
                          trailing: const Icon(
                            Icons.calendar_today_rounded,
                            color: SubakColors.forest,
                          ),
                          onTap: () async {
                            final DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: tanggalMulai,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() => tanggalMulai = picked);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: catatanController,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (opsional)',
                          counterText: '',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  key: const Key('btn_simpan_musim'),
                  onPressed: () {
                    if (formKey.currentState?.validate() == true) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text('Simpan & Aktifkan'),
                ),
              ],
            );
          },
        );
      },
    );

    final String namaBersih = namaController.text.trim();
    final String catatanBersih = catatanController.text.trim();
    namaController.dispose();
    catatanController.dispose();

    if (simpan != true || !mounted || !context.mounted) return;
    setState(() => _sedangProses = true);
    try {
      await provider.tambahMusimTanam(
        namaMusim: namaBersih,
        tanggalMulai: tanggalMulai,
        catatan: catatanBersih,
      );
      if (mounted && context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Musim "$namaBersih" diaktifkan (denda direset ke-1)',
            ),
          ),
        );
      }
    } on DuplicateDataException catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menambah musim: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }
}
