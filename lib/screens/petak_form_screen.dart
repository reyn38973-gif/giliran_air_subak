import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/petak_sawah.dart';
import '../providers/subak_provider.dart';
import '../services/subak_logic.dart';
import '../services/subak_repository.dart';
import '../theme/subak_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/organic_components.dart';

class PetakFormScreen extends StatefulWidget {
  const PetakFormScreen({super.key, this.petak});

  final PetakSawah? petak;

  @override
  State<PetakFormScreen> createState() => _PetakFormScreenState();
}

class _PetakFormScreenState extends State<PetakFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _namaPetaniController;
  late final TextEditingController _namaPetakController;
  late final TextEditingController _blokTempekController;
  late final TextEditingController _luasAreController;
  late final TextEditingController _urutanController;
  late final TextEditingController _catatanController;

  bool _isAktif = true;
  bool _sedangMenyimpan = false;

  bool get _isEditMode => widget.petak != null;

  @override
  void initState() {
    super.initState();
    final PetakSawah? p = widget.petak;
    final int defaultUrutan = context
        .read<SubakProvider>()
        .saranUrutanGiliranBerikutnya();

    _namaPetaniController = TextEditingController(text: p?.namaPetani ?? '');
    _namaPetakController = TextEditingController(text: p?.namaPetak ?? '');
    _blokTempekController = TextEditingController(text: p?.blokTempek ?? '');
    _luasAreController = TextEditingController(
      text: p != null
          ? (p.luasAre == p.luasAre.roundToDouble()
                ? p.luasAre.toInt().toString()
                : p.luasAre.toString())
          : '',
    );
    _urutanController = TextEditingController(
      text: (p?.urutanGiliran ?? defaultUrutan).toString(),
    );
    _catatanController = TextEditingController(text: p?.catatan ?? '');
    _isAktif = p?.isAktif ?? true;
  }

  @override
  void dispose() {
    _namaPetaniController.dispose();
    _namaPetakController.dispose();
    _blokTempekController.dispose();
    _luasAreController.dispose();
    _urutanController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  double? get _parsedLuas => SubakLogic.parseLuasAre(_luasAreController.text);

  @override
  Widget build(BuildContext context) {
    final double? luasPreview = _parsedLuas;
    final int? estimasiIuran = luasPreview != null
        ? SubakLogic.hitungIuranPokok(luasPreview)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Ubah Petak Sawah' : 'Tambah Petak Sawah'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('field_nama_petani'),
                controller: _namaPetaniController,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Nama Petani (Krama Subak)',
                  hintText: 'Contoh: I Wayan Sudarma',
                  counterText: '',
                ),
                validator: (String? value) {
                  final String bersih = value?.trim() ?? '';
                  if (bersih.isEmpty) {
                    return 'Nama petani wajib diisi';
                  }
                  if (bersih.length < 2) {
                    return 'Nama petani minimal 2 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_nama_petak'),
                controller: _namaPetakController,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nama / Kode Petak Sawah',
                  hintText: 'Contoh: Petak A-1',
                  counterText: '',
                ),
                validator: (String? value) {
                  final String bersih = value?.trim() ?? '';
                  if (bersih.isEmpty) {
                    return 'Nama petak sawah wajib diisi';
                  }
                  final bool duplikat = context
                      .read<SubakProvider>()
                      .isNamaPetakDipakai(
                        bersih,
                        abaikanPetakId: widget.petak?.id,
                      );
                  if (duplikat) {
                    return 'Nama petak "$bersih" sudah digunakan petak lain';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_blok_tempek'),
                controller: _blokTempekController,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Blok / Tempek',
                  hintText: 'Contoh: Tempek Hulu',
                  counterText: '',
                ),
                validator: (String? value) {
                  final String bersih = value?.trim() ?? '';
                  if (bersih.isEmpty) {
                    return 'Blok atau tempek wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('field_luas_are'),
                      controller: _luasAreController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Luas Sawah (are)',
                        hintText: 'Contoh: 35 atau 12,5',
                      ),
                      validator: (String? value) {
                        final String bersih = value?.trim() ?? '';
                        if (bersih.isEmpty) {
                          return 'Luas wajib diisi';
                        }
                        final double? angka = SubakLogic.parseLuasAre(bersih);
                        if (angka == null) {
                          return 'Luas harus angka 0,1–10.000 are';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('field_urutan_giliran'),
                      controller: _urutanController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Urutan Hulu–Hilir',
                        hintText: 'Contoh: 1',
                      ),
                      validator: (String? value) {
                        final String bersih = value?.trim() ?? '';
                        if (bersih.isEmpty) {
                          return 'Urutan wajib diisi';
                        }
                        final int? urutan = SubakLogic.parseUrutanGiliran(
                          bersih,
                        );
                        if (urutan == null) {
                          return 'Urutan harus bilangan bulat 1–10.000';
                        }
                        final bool duplikat = context
                            .read<SubakProvider>()
                            .isUrutanGiliranDipakai(
                              urutan,
                              abaikanPetakId: widget.petak?.id,
                            );
                        if (duplikat) {
                          return 'Nomor urut $urutan sudah digunakan petak lain';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (estimasiIuran != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SubakColors.softSage,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: SubakColors.forest,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.calculate_outlined,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Estimasi Iuran Proporsional',
                              style: TextStyle(
                                fontSize: 12,
                                color: SubakColors.textSecondary,
                              ),
                            ),
                            Text(
                              SubakFormatters.rupiah(estimasiIuran),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: SubakColors.forest,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Material(
                color: SubakColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: SubakColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  key: const Key('switch_petak_aktif'),
                  title: const Text(
                    'Petak Aktif Ikut Giliran',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Nonaktifkan bila sawah sedang bero atau tidak dialiri',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: SubakColors.textSecondary,
                    ),
                  ),
                  value: _isAktif,
                  onChanged: _sedangMenyimpan
                      ? null
                      : (bool val) => setState(() => _isAktif = val),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('field_catatan_petak'),
                controller: _catatanController,
                maxLines: 2,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Catatan Pintu Air (opsional)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 24),
              SubakPillButton(
                key: const Key('btn_simpan_petak'),
                label: _isEditMode ? 'Simpan Perubahan' : 'Simpan Petak',
                icon: Icons.check_rounded,
                isLoading: _sedangMenyimpan,
                onPressed: _sedangMenyimpan ? null : _simpan,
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

    final double? luas = SubakLogic.parseLuasAre(_luasAreController.text);
    final int? urutan = SubakLogic.parseUrutanGiliran(_urutanController.text);
    if (luas == null || urutan == null) return;

    setState(() => _sedangMenyimpan = true);
    try {
      final DateTime now = DateTime.now();
      final String? catatan = _catatanController.text.trim().isEmpty
          ? null
          : _catatanController.text.trim();

      final SubakProvider provider = context.read<SubakProvider>();

      if (_isEditMode) {
        await provider.ubahPetak(
          widget.petak!.copyWith(
            namaPetani: _namaPetaniController.text.trim(),
            namaPetak: _namaPetakController.text.trim(),
            blokTempek: _blokTempekController.text.trim(),
            luasAre: luas,
            urutanGiliran: urutan,
            isAktif: _isAktif,
            catatan: catatan,
            clearCatatan: catatan == null,
            updatedAt: now,
          ),
        );
      } else {
        await provider.tambahPetak(
          PetakSawah(
            namaPetani: _namaPetaniController.text.trim(),
            namaPetak: _namaPetakController.text.trim(),
            blokTempek: _blokTempekController.text.trim(),
            luasAre: luas,
            urutanGiliran: urutan,
            isAktif: _isAktif,
            catatan: catatan,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Data petak sawah berhasil diperbarui'
                  : 'Petak sawah berhasil ditambahkan',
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal menyimpan petak: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _sedangMenyimpan = false);
      }
    }
  }
}
