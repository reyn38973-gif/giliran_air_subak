import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/petak_sawah.dart';
import '../models/tagihan_iuran.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../services/subak_repository.dart';
import '../widgets/formatters.dart';

class IuranFormScreen extends StatefulWidget {
  const IuranFormScreen({super.key, this.tagihan});

  final TagihanIuran? tagihan;

  @override
  State<IuranFormScreen> createState() => _IuranFormScreenState();
}

class _IuranFormScreenState extends State<IuranFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _catatanController;

  int? _selectedPetakId;
  late DateTime _jatuhTempo;
  bool _isLunas = false;
  bool _sedangMenyimpan = false;

  bool get _isEditMode => widget.tagihan != null;

  @override
  void initState() {
    super.initState();
    final TagihanIuran? t = widget.tagihan;
    final SubakProvider provider = context.read<SubakProvider>();
    final List<PetakSawah> daftarPetak = provider.daftarPetak;

    if (t != null) {
      _selectedPetakId = t.petakId;
    } else {
      // Utamakan memilih petak pertama yang belum punya tagihan di musim aktif.
      PetakSawah? belumDitagih;
      for (final PetakSawah p in daftarPetak) {
        if (p.id != null && !provider.isTagihanSudahAda(p.id!)) {
          belumDitagih = p;
          break;
        }
      }
      _selectedPetakId =
          belumDitagih?.id ??
          (daftarPetak.isNotEmpty ? daftarPetak.first.id : null);
    }

    _jatuhTempo =
        t?.tanggalJatuhTempo ?? DateTime.now().add(const Duration(days: 14));
    _isLunas = t?.statusBayar == StatusBayar.lunas;
    _catatanController = TextEditingController(text: t?.catatan ?? '');
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SubakProvider provider = context.watch<SubakProvider>();
    final List<PetakSawah> daftarPetak = provider.daftarPetak;
    final PetakSawah? petakTerpilih = _selectedPetakId != null
        ? provider.cariPetakById(_selectedPetakId!)
        : null;
    final int? nominalPreview = petakTerpilih != null
        ? SubakLogic.hitungIuranPokok(petakTerpilih.luasAre)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Ubah Tagihan Iuran' : 'Tambah Tagihan Iuran',
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: const Key('dropdown_petak_iuran'),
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
                          '${p.namaPetak} — ${p.namaPetani} '
                          '(${SubakFormatters.luasAre(p.luasAre)})',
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
                  final bool sudahAda = context
                      .read<SubakProvider>()
                      .isTagihanSudahAda(
                        val,
                        abaikanTagihanId: widget.tagihan?.id,
                      );
                  if (sudahAda) {
                    return 'Tagihan iuran untuk petak ini di musim aktif sudah ada';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              if (nominalPreview != null && petakTerpilih != null)
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.primaryContainer
                      .withValues(alpha: 0.5),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Perhitungan Iuran Proporsional',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Luas ${SubakFormatters.luasAre(petakTerpilih.luasAre)} × '
                          '${SubakFormatters.rupiah(SubakLogic.tarifIuranPerSatuan)} / '
                          '${SubakLogic.satuanLuasIuranAre.toInt()} are',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Total: ${SubakFormatters.rupiah(nominalPreview)}',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              ListTile(
                key: const Key('field_jatuh_tempo'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                title: const Text('Tanggal Jatuh Tempo'),
                subtitle: Text(SubakFormatters.tanggal(_jatuhTempo)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _sedangMenyimpan
                    ? null
                    : () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: _jatuhTempo,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null && mounted) {
                          setState(() => _jatuhTempo = picked);
                        }
                      },
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sudah Lunas'),
                value: _isLunas,
                onChanged: _sedangMenyimpan
                    ? null
                    : (bool val) => setState(() => _isLunas = val),
              ),
              const SizedBox(height: 8),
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
                key: const Key('btn_simpan_iuran'),
                onPressed: _sedangMenyimpan ? null : _simpan,
                icon: _sedangMenyimpan
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isEditMode ? 'Simpan Perubahan' : 'Simpan Tagihan',
                ),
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
    final SubakProvider provider = context.read<SubakProvider>();
    final int? musimId = provider.musimAktif?.id;
    final PetakSawah? petak = _selectedPetakId != null
        ? provider.cariPetakById(_selectedPetakId!)
        : null;
    if (musimId == null || petak == null) return;

    setState(() => _sedangMenyimpan = true);
    try {
      final int nominal = SubakLogic.hitungIuranPokok(petak.luasAre);
      final String? catatan = _catatanController.text.trim().isEmpty
          ? null
          : _catatanController.text.trim();

      if (_isEditMode) {
        await provider.ubahTagihan(
          widget.tagihan!.copyWith(
            petakId: petak.id,
            luasAre: petak.luasAre,
            nominalIuran: nominal,
            tanggalJatuhTempo: _jatuhTempo,
            statusBayar: _isLunas ? StatusBayar.lunas : StatusBayar.belumLunas,
            tanggalBayar: _isLunas
                ? (widget.tagihan!.tanggalBayar ?? DateTime.now())
                : null,
            clearTanggalBayar: !_isLunas,
            catatan: catatan,
            clearCatatan: catatan == null,
          ),
        );
      } else {
        await provider.tambahTagihan(
          TagihanIuran(
            musimTanamId: musimId,
            petakId: petak.id!,
            luasAre: petak.luasAre,
            nominalIuran: nominal,
            tanggalJatuhTempo: _jatuhTempo,
            statusBayar: _isLunas ? StatusBayar.lunas : StatusBayar.belumLunas,
            tanggalBayar: _isLunas ? DateTime.now() : null,
            catatan: catatan,
          ),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Tagihan iuran berhasil diperbarui'
                  : 'Tagihan iuran berhasil ditambahkan',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } on DuplicateDataException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan tagihan: $e')));
      }
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }
}
