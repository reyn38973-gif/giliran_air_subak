enum StatusGiliran {
  terjadwal('terjadwal', 'Terjadwal'),
  berjalan('berjalan', 'Berjalan'),
  selesai('selesai', 'Selesai'),
  terlewat('terlewat', 'Terlewat');

  const StatusGiliran(this.kode, this.label);

  final String kode;
  final String label;

  static StatusGiliran fromKode(String kode) {
    return StatusGiliran.values.firstWhere(
      (e) => e.kode == kode,
      orElse: () => StatusGiliran.terjadwal,
    );
  }
}

class JadwalGiliran {
  const JadwalGiliran({
    this.id,
    required this.musimTanamId,
    required this.kodeSiklus,
    required this.petakId,
    required this.urutanSlot,
    required this.luasSaatJadwal,
    required this.durasiMenit,
    required this.waktuMulai,
    required this.waktuSelesai,
    this.status = StatusGiliran.terjadwal,
    this.catatan,
  });

  final int? id;
  final int musimTanamId;
  final String kodeSiklus;
  final int petakId;
  final int urutanSlot;
  final double luasSaatJadwal;
  final int durasiMenit;
  final DateTime waktuMulai;
  final DateTime waktuSelesai;
  final StatusGiliran status;
  final String? catatan;

  factory JadwalGiliran.fromMap(Map<String, dynamic> map) {
    return JadwalGiliran(
      id: map['id'] as int?,
      musimTanamId: map['musim_tanam_id'] as int,
      kodeSiklus: map['kode_siklus'] as String,
      petakId: map['petak_id'] as int,
      urutanSlot: map['urutan_slot'] as int,
      luasSaatJadwal: (map['luas_saat_jadwal'] as num).toDouble(),
      durasiMenit: map['durasi_menit'] as int,
      waktuMulai: DateTime.parse(map['waktu_mulai'] as String),
      waktuSelesai: DateTime.parse(map['waktu_selesai'] as String),
      status: StatusGiliran.fromKode(map['status'] as String? ?? 'terjadwal'),
      catatan: map['catatan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'musim_tanam_id': musimTanamId,
      'kode_siklus': kodeSiklus,
      'petak_id': petakId,
      'urutan_slot': urutanSlot,
      'luas_saat_jadwal': luasSaatJadwal,
      'durasi_menit': durasiMenit,
      'waktu_mulai': waktuMulai.toIso8601String(),
      'waktu_selesai': waktuSelesai.toIso8601String(),
      'status': status.kode,
      'catatan': catatan,
    };
  }

  JadwalGiliran copyWith({
    int? id,
    int? musimTanamId,
    String? kodeSiklus,
    int? petakId,
    int? urutanSlot,
    double? luasSaatJadwal,
    int? durasiMenit,
    DateTime? waktuMulai,
    DateTime? waktuSelesai,
    StatusGiliran? status,
    String? catatan,
    bool clearCatatan = false,
  }) {
    return JadwalGiliran(
      id: id ?? this.id,
      musimTanamId: musimTanamId ?? this.musimTanamId,
      kodeSiklus: kodeSiklus ?? this.kodeSiklus,
      petakId: petakId ?? this.petakId,
      urutanSlot: urutanSlot ?? this.urutanSlot,
      luasSaatJadwal: luasSaatJadwal ?? this.luasSaatJadwal,
      durasiMenit: durasiMenit ?? this.durasiMenit,
      waktuMulai: waktuMulai ?? this.waktuMulai,
      waktuSelesai: waktuSelesai ?? this.waktuSelesai,
      status: status ?? this.status,
      catatan: clearCatatan ? null : (catatan ?? this.catatan),
    );
  }
}
