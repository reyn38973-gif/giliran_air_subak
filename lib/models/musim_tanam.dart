class MusimTanam {
  const MusimTanam({
    this.id,
    required this.namaMusim,
    required this.tanggalMulai,
    this.tanggalSelesai,
    this.isAktif = false,
    this.catatan,
  });

  final int? id;
  final String namaMusim;
  final DateTime tanggalMulai;
  final DateTime? tanggalSelesai;
  final bool isAktif;
  final String? catatan;

  factory MusimTanam.fromMap(Map<String, dynamic> map) {
    return MusimTanam(
      id: map['id'] as int?,
      namaMusim: map['nama_musim'] as String,
      tanggalMulai: DateTime.parse(map['tanggal_mulai'] as String),
      tanggalSelesai: map['tanggal_selesai'] != null
          ? DateTime.parse(map['tanggal_selesai'] as String)
          : null,
      isAktif: (map['is_aktif'] as int? ?? 0) == 1,
      catatan: map['catatan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_musim': namaMusim,
      'tanggal_mulai': tanggalMulai.toIso8601String().split('T').first,
      'tanggal_selesai': tanggalSelesai?.toIso8601String().split('T').first,
      'is_aktif': isAktif ? 1 : 0,
      'catatan': catatan,
    };
  }

  MusimTanam copyWith({
    int? id,
    String? namaMusim,
    DateTime? tanggalMulai,
    DateTime? tanggalSelesai,
    bool clearTanggalSelesai = false,
    bool? isAktif,
    String? catatan,
    bool clearCatatan = false,
  }) {
    return MusimTanam(
      id: id ?? this.id,
      namaMusim: namaMusim ?? this.namaMusim,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      tanggalSelesai: clearTanggalSelesai
          ? null
          : (tanggalSelesai ?? this.tanggalSelesai),
      isAktif: isAktif ?? this.isAktif,
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
    );
  }
}
