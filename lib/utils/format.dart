import 'package:intl/intl.dart';

final _thb = NumberFormat.currency(locale: 'th_TH', symbol: '฿', decimalDigits: 2);
String thb(num v) => _thb.format(v);

final _date = DateFormat('d MMM yyyy', 'th_TH');
String dmy(DateTime dt) => _date.format(dt);
