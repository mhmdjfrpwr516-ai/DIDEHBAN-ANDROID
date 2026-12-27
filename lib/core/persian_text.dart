/// ویرایش متن مطابق دستور خط فارسی (فقط برای خروجی؛ داده پایگاه‌داده تغییر نمی‌کند)
import 'jalali.dart';

/// ایموجی و نمادهایی که در فونت نیستند (در PDF مربع می‌شوند)
final _emoji = RegExp(
    r'[\u{1F000}-\u{1FAFF}\u{2190}-\u{2BFF}\u{FE00}-\u{FE0F}\u{20E3}\u{200D}\u{E0000}-\u{E007F}]',
    unicode: true);

String stripEmoji(String s) => s
    .replaceAll(_emoji, '')
    .split('\n')
    .map((line) => line.trim())
    .join('\n')
    .trim();

String persianize(String? input) {
  var s = stripEmoji(input ?? '')
      .replaceAll('\r', '')
      .replaceAll('ي', 'ی')
      .replaceAll('ى', 'ی')
      .replaceAll('ك', 'ک');
  if (s.isEmpty) return s;
  // لینک‌ها و ایمیل‌ها دست نمی‌خورند
  final keep = <String>[];
  s = s.replaceAllMapped(RegExp(r'(https?://|www\.)\S+|\S+@\S+'), (m) {
    keep.add(m[0]!);
    return '\uE000';
  });
  const fa = r'[\u0621-\u064A\u067E\u0686\u0698\u06A9\u06AF\u06CC]';
  // نیم‌فاصله
  s = s.replaceAllMapped(
      RegExp('(^|\\s)(ن?می) +(?=$fa)', multiLine: true), (m) => '${m[1]}${m[2]}\u200C');
  s = s.replaceAllMapped(
      RegExp('($fa) +(ها|های|هایی|هایش|هایشان|ترین)(?!$fa)'), (m) => '${m[1]}\u200C${m[2]}');
  // نشانه‌گذاری
  s = s.replaceAllMapped(RegExp('($fa) *,'), (m) => '${m[1]}،');
  s = s.replaceAllMapped(RegExp('($fa) *;'), (m) => '${m[1]}؛');
  s = s.replaceAllMapped(RegExp('($fa) *\\?'), (m) => '${m[1]}؟');
  s = s.replaceAllMapped(RegExp('"([^"\n]*$fa[^"\n]*)"'), (m) => '«${m[1]}»');
  s = s.replaceAll(RegExp(r' +(?=[،؛؟!]|[.:](\s|$))'), '');
  s = s.replaceAllMapped(RegExp('([،؛؟])(?=$fa)'), (m) => '${m[1]} ');
  // ارقام فارسی، ممیز و درصد (واژه‌های دارای حرف لاتین دست نمی‌خورند)
  s = s.replaceAllMapped(RegExp(r'\S+'), (m) {
    var w = m[0]!;
    if (RegExp('[A-Za-z]').hasMatch(w)) return w;
    w = w.replaceAllMapped(
        RegExp(r'(?<![\d.])(\d+)\.(\d+)(?![\d.])'), (d) => '${d[1]}٫${d[2]}');
    return toPersianDigits(w).replaceAll('%', '٪');
  });
  var i = 0;
  return s.replaceAllMapped('\uE000', (_) => keep[i++]);
}
