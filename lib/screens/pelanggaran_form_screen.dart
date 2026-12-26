import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../widgets/formatters.dart';

class PelanggaranFormScreen extends StatefulWidget {
  const PelanggaranFormScreen({super.key});

  @override
  State<PelanggaranFormScreen> createState() => _PelanggaranFormScreenState();
}

class _PelanggaranFormScreenState extends State<PelanggaranFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _jenisController = TextEditingController(
    text: 'Membuka pintu air di luar jadwal giliran',
  );
  final TextEditingController _catatanController = TextEditingController();

  int? _selectedPetakId;
  DateTime _tanggalPelanggaran = DateTime.now();
  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    final List<PetakSawah> daftarPetak = context
        .read<SubakProvider>()
        .daftarPetak;
    _selectedPetakId = daftarPetak.isNotEmpty ? daftarPetak.first.id : null;
  }

  @override
  void dispose() {
    _jenisController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final List<PetakSawah> daftarPetak = provider.daftarPetak;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final int pelanggaranKe = _selectedPetakId != null
        ? provider.hitungPelanggaranBerikutnya(_selectedPetakId!)
        : 1;
    final int nominalDenda = SubakLogic.hitungDendaPelanggaran(pelanggaranKe);

    return Scaffold(
      appBar: AppBar(title: const Text('Catat Pelanggaran Air')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: const Key('dropdown_petak_pelanggaran'),
                value: _selectedPetakId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pilih Petak Sawah',
                  border: OutlineInputBorder(),
                ),
                items: daftarPetak
                    .where((p) => p.id != null)
                    .map(
                      (p) => DropdownMenuItem<int>(
                        value: p.id,
                        child: Text(
                          '${p.namaPetak} — ${p.namaPetani}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _sedangMenyimpan
                    ? null
                    : (int? val) => setState(() => _selectedPetakId = val),
                validator: (int? val) {
                  if (val == null) return 'Petak sawah wajib dipilih';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                color: scheme.errorContainer.withValues(alpha: 0.6),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Musim Aktif: ${provider.musimAktif?.namaMusim ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pelanggaran ke-$pelanggaranKe pada musim ini',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Nominal Denda: ${SubakFormatters.rupiah(nominalDenda)}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.error,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Aturan: ke-1 Rp50.000, lalu 2x lipat tiap pelanggaran '
                        'berikutnya (reset otomatis saat ganti musim).',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_jenis_pelanggaran'),
                controller: _jenisController,
                maxLines: 2,
                maxLength: 150,
                decoration: const InputDecoration(
                  labelText: 'Jenis / Deskripsi Pelanggaran',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (String? value) {
                  final String bersih = value?.trim() ?? '';
                  if (bersih.isEmpty) {
                    return 'Deskripsi pelanggaran wajib diisi';
                  }
                  if (bersih.length < 3) {
                    return 'Deskripsi pelanggaran minimal 3 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                title: const Text('Tanggal Pelanggaran'),
                subtitle: Text(SubakFormatters.tanggal(_tanggalPelanggaran)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _sedangMenyimpan
                    ? null
                    : () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: _tanggalPelanggaran,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null && mounted) {
                          setState(() => _tanggalPelanggaran = picked);
                        }
                      },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _catatanController,
                maxLines: 2,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('btn_simpan_pelanggaran'),
                onPressed: _sedangMenyimpan ? null : _simpan,
                icon: _sedangMenyimpan
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Simpan Pelanggaran'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan) return;
    if (_formKey.currentState?.validate() != true) return;
    if (_selectedPetakId == null) return;

    setState(() => _sedangMenyimpan = true);
    try {
      await context.read<SubakProvider>().catatPelanggaran(
        petakId: _selectedPetakId!,
        jenisPelanggaran: _jenisController.text.trim(),
        tanggalPelanggaran: _tanggalPelanggaran,
        catatan: _catatanController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pelanggaran air berhasil dicatat')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mencatat pelanggaran: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }
}
