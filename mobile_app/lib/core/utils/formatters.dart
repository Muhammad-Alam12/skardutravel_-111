import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static final _money = NumberFormat.decimalPattern('en_US');
  static final _apiDate = DateFormat('yyyy-MM-dd');
  static final _niceDate = DateFormat('d MMM yyyy');
  static final _dateTime = DateFormat('d MMM, h:mm a');

  static String pkr(num amount) => 'Rs ${_money.format(amount.round())}';
  static String apiDate(DateTime d) => _apiDate.format(d);
  static String date(DateTime? d) => d == null ? '-' : _niceDate.format(d.toLocal());
  static String dateTime(DateTime? d) => d == null ? '-' : _dateTime.format(d.toLocal());
  static String km(double? km) => km == null ? '' : '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';

  static String duration(double minutes) {
    final m = minutes.round();
    if (m < 60) return '$m min';
    return '${m ~/ 60} h ${m % 60} min';
  }
}
