import 'package:intl/intl.dart';

class SubakFormatters {
  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static const List<String> _namaBulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String rupiah(int nominal) => _rupiahFormat.format(nominal);

  static String luasAre(double luas) {
    if (luas == luas.roundToDouble()) {
      return '${luas.toInt()} are';
    }
    return '${luas.toStringAsFixed(1).replaceAll('.', ',')} are';
  }

  static String tanggal(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')} '
        '${_namaBulan[dt.month - 1]} ${dt.year}';
  }

  static String tanggalJam(DateTime dt) {
    final String jam = dt.hour.toString().padLeft(2, '0');
    final String menit = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')} '
        '${_namaBulan[dt.month - 1]} $jam:$menit';
  }
}
