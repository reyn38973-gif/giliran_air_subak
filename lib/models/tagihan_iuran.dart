enum StatusBayar {
  belumLunas('belum_lunas', 'Belum Lunas'),
  lunas('lunas', 'Lunas');

  const StatusBayar(this.kode, this.label);

  final String kode;
  final String label;

  static StatusBayar fromKode(String kode) {
    return StatusBayar.values.firstWhere(
      (e) => e.kode == kode,
      orElse: () => StatusBayar.belumLunas,
    );
  }
}

class TagihanIuran {
  const TagihanIuran({
    this.id,
    required this.musimTanamId,
    required this.petakId,
    required this.luasAre,
    required this.nominalIuran,
    required this.tanggalJatuhTempo,
    this.statusBayar = StatusBayar.belumLunas,
    this.tanggalBayar,
    this.catatan,
  });

  final int? id;
  final int musimTanamId;
  final int petakId;
  final double luasAre;
  final int nominalIuran;
  final DateTime tanggalJatuhTempo;
  final StatusBayar statusBayar;
  final DateTime? tanggalBayar;
  final String? catatan;

  factory TagihanIuran.fromMap(Map<String, dynamic> map) {
    return TagihanIuran(
      id: map['id'] as int?,
      musimTanamId: map['musim_tanam_id'] as int,
      petakId: map['petak_id'] as int,
      luasAre: (map['luas_are'] as num).toDouble(),
      nominalIuran: map['nominal_iuran'] as int,
      tanggalJatuhTempo: DateTime.parse(map['tanggal_jatuh_tempo'] as String),
      statusBayar: StatusBayar.fromKode(
        map['status_bayar'] as String? ?? 'belum_lunas',
      ),
      tanggalBayar: map['tanggal_bayar'] != null
          ? DateTime.parse(map['tanggal_bayar'] as String)
          : null,
      catatan: map['catatan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'musim_tanam_id': musimTanamId,
      'petak_id': petakId,
      'luas_are': luasAre,
      'nominal_iuran': nominalIuran,
      'tanggal_jatuh_tempo': tanggalJatuhTempo
          .toIso8601String()
          .split('T')
          .first,
      'status_bayar': statusBayar.kode,
      'tanggal_bayar': tanggalBayar?.toIso8601String(),
      'catatan': catatan,
    };
  }

  TagihanIuran copyWith({
    int? id,
    int? musimTanamId,
    int? petakId,
    double? luasAre,
    int? nominalIuran,
    DateTime? tanggalJatuhTempo,
    StatusBayar? statusBayar,
    DateTime? tanggalBayar,
    bool clearTanggalBayar = false,
    String? catatan,
    bool clearCatatan = false,
  }) {
    return TagihanIuran(
      id: id ?? this.id,
      musimTanamId: musimTanamId ?? this.musimTanamId,
      petakId: petakId ?? this.petakId,
      luasAre: luasAre ?? this.luasAre,
      nominalIuran: nominalIuran ?? this.nominalIuran,
      tanggalJatuhTempo: tanggalJatuhTempo ?? this.tanggalJatuhTempo,
      statusBayar: statusBayar ?? this.statusBayar,
      tanggalBayar: clearTanggalBayar
          ? null
          : (tanggalBayar ?? this.tanggalBayar),
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
    );
  }
}
