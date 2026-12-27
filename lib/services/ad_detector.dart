/// services/ad_detector.dart - تشخیص خبر تبلیغاتی با امتیازدهی
library;

class AdDetector {
  static const threshold = 4;

  static const _strong = ['#تبلیغ', '#آگهی', 'تبلیغات', 'آگهی تبلیغاتی', 'فروش ویژه', 'تخفیف ویژه', 'فروش اقساطی'];
  static const _weak = [
    'گارانتی', 'قیمت مناسب', 'وام بانکی', 'تخفیف', 'اقساط', 'سفارش', 'خرید', 'فروش', 'فروشگاه', 'تومان', 'رزرو', 'ثبت‌نام کنید',
    'تماس بگیرید', 'جهت اطلاعات بیشتر', 'مشاوره رایگان', 'ارسال رایگان', 'آدرس:', 'شعبه',
  ];

  /// دلیل‌ها را برمی‌گرداند؛ لیست خالی یعنی تبلیغ نیست
  static List<String> reasons(String text,
      {List<String> extra = const [], String channel = 'AzarBakhish_ir'}) {
    // ارقام فارسی و عربی به انگلیسی
    final t = text.replaceAllMapped(RegExp('[۰-۹٠-٩]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return '${c >= 0x06F0 ? c - 0x06F0 : c - 0x0660}';
    });
    var score = 0;
    final found = <String>[];
    for (final w in [..._strong, ...extra]) {
      if (t.contains(w)) {
        score += 4;
        found.add(w);
      }
    }
    var weak = 0;
    for (final w in _weak) {
      if (weak < 3 && t.contains(w)) {
        weak++;
        score += 1;
        found.add(w);
      }
    }
    if (RegExp(r'(?<!\d)(\+98|0)9\d{2}[\s-]?\d{3}[\s-]?\d{4}(?!\d)').hasMatch(t)) {
      score += 3;
      found.add('شماره تماس');
    }
    if (RegExp('(instagram\\.com|t\\.me/(?!$channel))', caseSensitive: false).hasMatch(t)) {
      score += 1;
      found.add('لینک بیرونی');
    }
    return score >= threshold ? found : const [];
  }
}
