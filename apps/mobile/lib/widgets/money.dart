import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'common.dart';

/// المبلغ بأرقام لاتينية: الصحيح بلا كسور، وما فيه هللات بخانتين.
String money(double value) {
  final halalas = (value.abs() * 100).round();
  final text = NumberFormat(halalas % 100 == 0 ? '#,##0' : '#,##0.00', 'en').format(halalas / 100);
  return ltr(value < 0 && halalas > 0 ? '−$text' : text);
}

/// التاريخ الميلادي باسم اليوم، بأرقام لاتينية في اللغتين.
String longDate(DateTime date, Locale locale, {bool weekday = true}) {
  final text = DateFormat(weekday ? 'EEEE d MMMM yyyy' : 'd MMMM yyyy', locale.languageCode).format(date);
  return text.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
}
