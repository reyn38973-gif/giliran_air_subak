class PetakSawah {
  const PetakSawah({
    this.id,
    required this.namaPetani,
    required this.namaPetak,
    required this.blokTempek,
    required this.luasAre,
    required this.urutanGiliran,
    this.isAktif = true,
    this.catatan,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String namaPetani;
  final String namaPetak;
  final String blokTempek;
  final double luasAre;
  final int urutanGiliran;
  final bool isAktif;
  final String? catatan;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory PetakSawah.fromMap(Map<String, dynamic> map) {
    return PetakSawah(
      id: map['id'] as int?,
      namaPetani: map['nama_petani'] as String,
      namaPetak: map['nama_petak'] as String,
      blokTempek: map['blok_tempek'] as String,
      luasAre: (map['luas_are'] as num).toDouble(),
      urutanGiliran: map['urutan_giliran'] as int,
      isAktif: (map['is_aktif'] as int? ?? 1) == 1,
      catatan: map['catatan'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_petani': namaPetani,
      'nama_petak': namaPetak,
      'blok_tempek': blokTempek,
      'luas_are': luasAre,
      'urutan_giliran': urutanGiliran,
      'is_aktif': isAktif ? 1 : 0,
      'catatan': catatan,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  PetakSawah copyWith({
    int? id,
    String? namaPetani,
    String? namaPetak,
    String? blokTempek,
    double? luasAre,
    int? urutanGiliran,
    bool? isAktif,
    String? catatan,
    bool clearCatatan = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PetakSawah(
      id: id ?? this.id,
      namaPetani: namaPetani ?? this.namaPetani,
      namaPetak: namaPetak ?? this.namaPetak,
      blokTempek: blokTempek ?? this.blokTempek,
      luasAre: luasAre ?? this.luasAre,
      urutanGiliran: urutanGiliran ?? this.urutanGiliran,
      isAktif: isAktif ?? this.isAktif,
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
