import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/musim_tanam.dart';
import '../providers/subak_provider.dart';
import 'formatters.dart';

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

class _MusimTanamSheet extends StatelessWidget {
  const _MusimTanamSheet();

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final List<MusimTanam> daftarMusim = provider.daftarMusim;
    final int? aktifId = provider.musimAktif?.id;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kelola Musim Tanam',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton.tonalIcon(
                  key: const Key('btn_tambah_musim_baru'),
                  onPressed: () => _tampilkanDialogTambahMusim(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Musim Baru'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Mengganti atau menambah musim tanam baru otomatis mereset '
              'hitungan pelanggaran ke-1 (Rp50.000) untuk musim tersebut.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: daftarMusim.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int index) {
                  final MusimTanam musim = daftarMusim[index];
                  final bool isSelected = musim.id == aktifId;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    tileColor: isSelected
                        ? Theme.of(context).colorScheme.primaryContainer
                              .withValues(alpha: 0.4)
                        : null,
                    leading: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    title: Text(
                      musim.namaMusim,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Mulai ${SubakFormatters.tanggal(musim.tanggalMulai)}'
                      '${musim.catatan != null ? ' • ${musim.catatan}' : ''}',
                    ),
                    trailing: isSelected
                        ? const Chip(label: Text('Aktif'))
                        : null,
                    onTap: () async {
                      if (musim.id != null && !isSelected) {
                        await context.read<SubakProvider>().pilihMusimAktif(
                          musim.id!,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Musim aktif diubah ke ${musim.namaMusim}',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanDialogTambahMusim(BuildContext context) async {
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
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      key: const Key('field_nama_musim'),
                      controller: namaController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Musim Tanam',
                        hintText: 'Contoh: MT II 2026 (Gadu)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama musim tanam wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tanggal Mulai'),
                      subtitle: Text(SubakFormatters.tanggal(tanggalMulai)),
                      trailing: const Icon(Icons.calendar_today),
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
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: catatanController,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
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

    if (simpan == true && context.mounted) {
      await context.read<SubakProvider>().tambahMusimTanam(
        namaMusim: namaController.text,
        tanggalMulai: tanggalMulai,
        catatan: catatanController.text,
      );
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Musim "${namaController.text.trim()}" diaktifkan (denda direset)',
            ),
          ),
        );
      }
    }

    namaController.dispose();
    catatanController.dispose();
  }
}
