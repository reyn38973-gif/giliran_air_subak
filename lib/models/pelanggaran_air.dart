import 'tagihan_iuran.dart';

class PelanggaranAir {
  const PelanggaranAir({
    this.id,
    required this.musimTanamId,
    required this.petakId,
    required this.pelanggaranKe,
    required this.nominalDenda,
    required this.jenisPelanggaran,
    required this.tanggalPelanggaran,
    this.statusBayar = StatusBayar.belumLunas,
    this.catatan,
  });

  final int? id;
  final int musimTanamId;
  final int petakId;
  final int pelanggaranKe;
  final int nominalDenda;
  final String jenisPelanggaran;
  final DateTime tanggalPelanggaran;
  final StatusBayar statusBayar;
  final String? catatan;

  factory PelanggaranAir.fromMap(Map<String, dynamic> map) {
    return PelanggaranAir(
      id: map['id'] as int?,
      musimTanamId: map['musim_tanam_id'] as int,
      petakId: map['petak_id'] as int,
      pelanggaranKe: map['pelanggaran_ke'] as int,
      nominalDenda: map['nominal_denda'] as int,
      jenisPelanggaran: map['jenis_pelanggaran'] as String,
      tanggalPelanggaran: DateTime.parse(map['tanggal_pelanggaran'] as String),
      statusBayar: StatusBayar.fromKode(
        map['status_bayar'] as String? ?? 'belum_lunas',
      ),
      catatan: map['catatan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'musim_tanam_id': musimTanamId,
      'petak_id': petakId,
      'pelanggaran_ke': pelanggaranKe,
      'nominal_denda': nominalDenda,
      'jenis_pelanggaran': jenisPelanggaran,
      'tanggal_pelanggaran': tanggalPelanggaran
          .toIso8601String()
          .split('T')
          .first,
      'status_bayar': statusBayar.kode,
      'catatan': catatan,
    };
  }

  PelanggaranAir copyWith({
    int? id,
    int? musimTanamId,
    int? petakId,
    int? pelanggaranKe,
    int? nominalDenda,
    String? jenisPelanggaran,
    DateTime? tanggalPelanggaran,
    StatusBayar? statusBayar,
    String? catatan,
    bool clearCatatan = false,
  }) {
    return PelanggaranAir(
      id: id ?? this.id,
      musimTanamId: musimTanamId ?? this.musimTanamId,
      petakId: petakId ?? this.petakId,
      pelanggaranKe: pelanggaranKe ?? this.pelanggaranKe,
      nominalDenda: nominalDenda ?? this.nominalDenda,
      jenisPelanggaran: jenisPelanggaran ?? this.jenisPelanggaran,
      tanggalPelanggaran: tanggalPelanggaran ?? this.tanggalPelanggaran,
      statusBayar: statusBayar ?? this.statusBayar,
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
    );
  }
}
