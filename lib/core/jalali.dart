/// core/jalali.dart
/// توابع تاریخ جلالی - متناظر core/jalali.py نسخه ویندوز
/// با استفاده از پکیج shamsi_date

import 'package:shamsi_date/shamsi_date.dart';

/// تبدیل اعداد لاتین به ارقام فارسی (متناظر to_persian_digits)
String toPersianDigits(String text) {
  const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  String out = text;
  for (int i = 0; i < en.length; i++) {
    out = out.replaceAll(en[i], fa[i]);
  }
  return out;
}

/// تبدیل ارقام فارسی به لاتین
String toEnglishDigits(String text) {
  const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  String out = text;
  for (int i = 0; i < fa.length; i++) {
    out = out.replaceAll(fa[i], en[i]);
  }
  return out;
}

const List<String> _monthNames = [
  "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
  "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند",
];

/// قالب تاریخ جلالی کامل (متناظر jalali_str) مثال: ۱۴۰۴/۰۸/۲۳
String jalaliStr(DateTime? dt) {
  if (dt == null) return "-";
  final j = Jalali.fromDateTime(dt);
  return toPersianDigits(
      "${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}");
}

/// قالب تاریخ با نام ماه: ۲۳ آبان ۱۴۰۴
String jalaliStrLong(DateTime? dt) {
  if (dt == null) return "-";
  final j = Jalali.fromDateTime(dt);
  return "${toPersianDigits(j.day.toString())} ${_monthNames[j.month - 1]} ${toPersianDigits(j.year.toString())}";
}

/// تاریخ + ساعت: ۱۴۰۴/۰۸/۲۳ - ۱۴:۳۰
String jalaliDateTime(DateTime? dt) {
  if (dt == null) return "-";
  final j = Jalali.fromDateTime(dt);
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return "${jalaliStr(dt)} - ${toPersianDigits("$hh:$mm")}";
}

/// تبدیل تاریخ جلالی به میلادی
DateTime jalaliToGregorian(int jy, int jm, int jd) {
  final max = Jalali(jy, jm, 1).monthLength;
  return Jalali(jy, jm, jd > max ? max : jd).toDateTime();
}

/// امروز به‌صورت جلالی
Jalali todayJalali() {
  return Jalali.fromDateTime(DateTime.now());
}

/// قالب تاریخ میلادی برای ذخیره در دیتابیس (ISO)
String dbDate(DateTime dt) {
  return "${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
}

/// قالب تاریخ‌وقت میلادی برای ذخیره در دیتابیس
String dbDateTime(DateTime dt) {
  return "${dbDate(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
}

/// خواندن تاریخ از رشته دیتابیس (ISO یا datetime)
DateTime? parseDbDate(String? s) {
  if (s == null || s.isEmpty) return null;
  try {
    s = s.trim().replaceFirst('T', ' ');
    if (s.contains(' ')) {
      final parts = s.split(' ');
      final dp = parts[0].split('-').map(int.parse).toList();
      int hh = 0, mm = 0, ss = 0;
      if (parts.length > 1) {
        final tp = parts[1].split(':').map(int.parse).toList();
        hh = tp[0];
        mm = tp.length > 1 ? tp[1] : 0;
        ss = tp.length > 2 ? tp[2] : 0;
      }
      return DateTime(dp[0], dp[1], dp[2], hh, mm, ss);
    }
    final dp = s.split('-').map(int.parse).toList();
    return DateTime(dp[0], dp[1], dp[2]);
  } catch (_) {
    return null;
  }
}
