/// جوال سعودي بأي صيغة يكتبها المستخدم (05…، 5…، ‎+966…، 00966…، بأرقام عربية أو لاتينية) إلى ‎+9665XXXXXXXX.
String? normalizeSaudiMobile(String input) {
  var digits = input
      .replaceAllMapped(RegExp('[\u0660-\u0669\u06F0-\u06F9]'), (m) {
        final unit = m[0]!.codeUnitAt(0);
        return String.fromCharCode(0x30 + unit - (unit >= 0x06F0 ? 0x06F0 : 0x0660));
      })
      .replaceAll(RegExp(r'[\s\-().]'), '');
  if (digits.startsWith('+')) {
    digits = digits.substring(1);
  } else if (digits.startsWith('00')) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('966')) digits = digits.substring(3);
  if (digits.startsWith('0')) digits = digits.substring(1);
  return RegExp(r'^5\d{8}$').hasMatch(digits) ? '+966$digits' : null;
}

/// كما في لوحة الشاشات: ‎+966 5• ••• 4412
String maskPhone(String e164) {
  final local = e164.replaceFirst('+966', '');
  if (local.length != 9) return e164;
  return '+966 ${local[0]}• ••• ${local.substring(5)}';
}
