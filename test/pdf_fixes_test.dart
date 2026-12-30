// test/pdf_fixes_test.dart
// تست‌های رگرسیون رفع ایرادهای موتور PDF (نسخه ۲.۲.۲):
// پس‌زمینه سفید، متادیتای کامل، لینک کلیک‌پذیر، تصویر خراب، ردیف آمار در فهرست،
// ادامه جمع‌بندی در همان صفحه و شمارش درست صفحات بین پاس‌ها

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:dideban/services/pdf_service.dart';

const _cfg = DidebanPdfConfig(
  unitName: "واحد پایش اخبار شهرستان خوی",
  organizationName: "سازمان",
  headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
  footerText: "نرم‌افزار دیده‌بان",
);

DidebanArticlePdf _art(
  int i, {
  List<Uint8List> images = const [],
  Uint8List? logo,
  String? url,
  String? content,
}) =>
    DidebanArticlePdf(
      title: "خبر آزمایشی شماره $i درباره پروژه‌های عمرانی شهرستان خوی",
      category: "اخبار عمرانی",
      sourceName: "خبرگزاری رسمی",
      sourceUrl: url ?? "https://example.com/news/$i",
      location: "خوی",
      region: "خوی",
      keywords: "خوی، پروژه، خبر $i",
      summary: "خلاصه خبر $i: بخشی از پروژه‌های شهرستان افتتاح شد.",
      content: content ??
          "متن کامل خبر $i. پروژه‌های عمرانی شهرستان خوی با حضور مسئولان افتتاح شد.",
      notes: "",
      importance: 3,
      publishedAt: DateTime(2025, 11, 1),
      registeredAt: DateTime(2025, 11, 2),
      images: images,
      sourceLogo: logo,
    );

Future<(Map<String, Object?>, List<int>)> _gen(
  String slug,
  List<DidebanArticlePdf> arts, {
  bool includeImages = true,
  bool includeToc = true,
  bool includeStats = true,
  String template = "standard",
}) async {
  final dir = Directory("build/pdf_sample");
  if (!await dir.exists()) await dir.create(recursive: true);
  final path = "${dir.path}/fixes_$slug.pdf";
  final res = await PdfService().generatePaishnameh(
    articles: arts,
    outputPath: path,
    config: _cfg,
    reportNumber: "DID-FIX-$slug",
    periodStart: DateTime(2025, 11, 1),
    periodEnd: DateTime(2025, 11, 21),
    includeImages: includeImages,
    includeToc: includeToc,
    includeStats: includeStats,
    template: template,
    statusCounts: {
      "approved": arts.length,
      "pending": 0,
      "rejected": 0,
      "draft": 0,
    },
  );
  final bytes = await File(path).readAsBytes();
  return (res, bytes);
}

/// تعداد واقعی صفحات سند از روی دیکشنری صفحه‌ها (بدون احتیاج به کتابخانه)
int _countPages(List<int> bytes) {
  final s = latin1.decode(bytes, allowInvalid: true);
  return RegExp(r'/Type\s*/Page\b').allMatches(s).length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('شمارش صفحات برگشتی با تعداد واقعی صفحات سند برابر است', () async {
    final arts = List.generate(12, (i) => _art(i + 1));
    final (res, bytes) = await _gen("count", arts, includeStats: true);
    expect(res["pages"], _countPages(bytes),
        reason: "totalPages نباید بین پاس‌های تولید انباشته شود");
    final sp = res["section_pages"] as List<int>;
    expect(sp[0], greaterThan(2), reason: "صفحه آمار باید بعد از اخبار باشد");
    expect(sp[1], greaterThan(sp[0]), reason: "جمع‌بندی بعد از آمار");
    expect(sp[1], lessThanOrEqualTo(res["pages"] as int));
  });

  test('متادیتای سند شامل CreationDate، ModDate، Keywords و Producer است',
      () async {
    final (_, bytes) = await _gen("meta", [_art(1)]);
    final s = latin1.decode(bytes, allowInvalid: true);
    expect(s.contains("/CreationDate"), true);
    expect(s.contains("/ModDate"), true,
        reason: "ModDate قبلاً خالی بود و باید پر شود");
    expect(s.contains("/Keywords"), true);
    expect(s.contains("/Producer"), true);
    expect(s.contains("/Title"), true);
  });

  test('آدرس منبع به صورت پیوند کلیک‌پذیر (Annotation) درج می‌شود', () async {
    final url = "https://example.com/news/click-test";
    final (_, bytes) = await _gen("link", [_art(1, url: url)]);
    final s = latin1.decode(bytes, allowInvalid: true);
    expect(s.contains("/Subtype/Link"), true,
        reason: "پیوند باید به عنوان Annotation لینک درج شود");
    expect(s.contains("/URI"), true);
    expect(s.contains(url), true);
  });

  test('تصویر خراب و لوگوی خراب نادیده گرفته می‌شود و تولید کامل می‌شود',
      () async {
    final garbage = Uint8List.fromList(
        List<int>.generate(400, (i) => (i * 37 + 11) % 256));
    final (resBad, bytesBad) = await _gen(
      "corrupt_img",
      [_art(1, images: [garbage, garbage], logo: garbage)],
    );
    final (resClean, bytesClean) = await _gen(
      "corrupt_img_clean",
      [_art(1)],
    );
    expect(resBad["ok"], true);
    expect(resBad["pages"], resClean["pages"],
        reason: "تصویر خراب نباید صفحه یا ساختار را تغییر دهد");
    // تعداد XObjectهای تصویری باید دقیقاً برابر اجرای بدون تصویر خبر باشد؛
    // (لوگوهای پیش‌فرض جلد/سربرگ/پایان در هر دو اجرا وجود دارند)
    int countImages(List<int> b) =>
        RegExp(r"/Subtype/Image").allMatches(latin1.decode(b, allowInvalid: true)).length;
    expect(countImages(bytesBad), countImages(bytesClean),
        reason: "هیچ تصویر نامعتبری نباید در PDF درج شود");
  });

  test('لوگوی سازمانی خراب (تنظیمات) مانع تولید نمی‌شود', () async {
    final tmp = File(
        "${Directory.systemTemp.path}/dideban_bad_logo_${DateTime.now().millisecondsSinceEpoch}.png");
    await tmp.writeAsString("this is not a png file");
    final path = "build/pdf_sample/fixes_bad_logo.pdf";
    final res = await PdfService().generatePaishnameh(
      articles: [_art(1)],
      outputPath: path,
      config: DidebanPdfConfig(
        unitName: "واحد پایش اخبار شهرستان خوی",
        organizationName: "سازمان",
        headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
        footerText: "نرم‌افزار دیده‌بان",
        logoLeft: tmp.path,
        logoRight: tmp.path,
        appLogoPdf: tmp.path,
      ),
      reportNumber: "DID-FIX-BADLOGO",
      includeImages: true,
      includeToc: true,
      includeStats: false,
      template: "standard",
      statusCounts: const {"approved": 1},
    );
    expect(res["ok"], true);
    final bytes = await File(path).readAsBytes();
    expect(latin1.decode(bytes, allowInvalid: true).contains("/Subtype /Image"),
        false);
    await tmp.delete();
  });

  test('PNG ناقص (هدر سالم، بدنه بریده) نادیده گرفته می‌شود', () async {
    final full = await File("assets/images/logo_dideban.png").readAsBytes();
    final truncated = Uint8List.sublistView(full, 0, 40);
    final (res, bytes) = await _gen(
      "truncated_png",
      [_art(1, images: [truncated], logo: truncated)],
    );
    final (resClean, bytesClean) = await _gen("truncated_png_clean", [_art(1)]);
    expect(res["ok"], true);
    expect(res["pages"], resClean["pages"]);
    int countImages(List<int> b) =>
        RegExp(r"/Subtype/Image").allMatches(latin1.decode(b, allowInvalid: true)).length;
    expect(countImages(bytes), countImages(bytesClean),
        reason: "PNG بریده‌شده نباید وارد PDF شود");
  });

  test('PNG با ساختار سالم ولی داده خراب: سقوط امن بدون تصویر تولید را کامل می‌کند',
      () async {
    // ساختار چانک‌ها سالم است (IHDR + IDAT + IEND) و MemoryImage ساخته می‌شود،
    // ولی داده فشرده IDAT خراب است و doc.save() خطا می‌دهد؛ موتور باید بدون
    // تصویر (و در صورت لزوم بدون لوگوها) دوباره تولید کند
    final full = await File("assets/images/logo_dideban.png").readAsBytes();
    final corrupt = Uint8List.fromList(full);
    final idat = latin1.decode(corrupt, allowInvalid: true).indexOf("IDAT");
    expect(idat, greaterThan(0));
    for (var k = idat + 12; k < idat + 40 && k < corrupt.length; k++) {
      corrupt[k] ^= 0x5A;
    }
    final tmp = File(
        "${Directory.systemTemp.path}/dideban_badidat_${DateTime.now().millisecondsSinceEpoch}.png");
    await tmp.writeAsBytes(corrupt);
    final path = "build/pdf_sample/fixes_corrupt_idat_png.pdf";
    final res = await PdfService().generatePaishnameh(
      articles: [_art(1, images: [corrupt], logo: corrupt)],
      outputPath: path,
      config: DidebanPdfConfig(
        unitName: "واحد پایش اخبار شهرستان خوی",
        organizationName: "سازمان",
        headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
        footerText: "نرم‌افزار دیده‌بان",
        logoLeft: tmp.path,
        logoRight: tmp.path,
        appLogoPdf: tmp.path,
      ),
      reportNumber: "DID-FIX-BADIDAT",
      includeImages: true,
      includeToc: true,
      includeStats: false,
      template: "standard",
      statusCounts: const {"approved": 1},
    );
    expect(res["ok"], true);
    final bytes = await File(path).readAsBytes();
    final s = latin1.decode(bytes, allowInvalid: true);
    expect(s.startsWith("%PDF-"), true);
    expect(s.contains("/Subtype/Image"), false,
        reason: "هیچ تصویر خرابی نباید در PDF نهایی بماند");
    expect(s.contains("/ModDate"), true);
    await tmp.delete();
  });

  test('با خاموش بودن آمار، صفحه آمار وجود ندارد و ردیف آن در فهرست درج نمی‌شود',
      () async {
    final arts = List.generate(3, (i) => _art(i + 1));
    final (resOff, _) = await _gen("stats_off", arts, includeStats: false);
    final (resOn, _) = await _gen("stats_on", arts, includeStats: true);
    final spOff = resOff["section_pages"] as List<int>;
    expect(spOff[0], 0, reason: "صفحه آمار نباید ثبت شود");
    expect(spOff[1], greaterThan(2));
    expect(resOff["pages"], greaterThanOrEqualTo(spOff[1]));
    expect((resOn["pages"] as int), greaterThan(resOff["pages"] as int),
        reason: "با آمار روشن، صفحه(های) آمار اضافه می‌شود");
    // متن ساختاری ردیف آمار فقط مشروط به includeStats ساخته می‌شود
    final src = File("lib/services/pdf_service.dart").readAsStringSync();
    expect(
        src.contains(
            'if (includeStats) ("تحلیل و آمار گزارش", 0),\n        ("جمع‌بندی گزارش", 1),'),
        true);
  });

  test('جمع‌بندی در صورت وجود فضای کافی در همان صفحه آخر ادامه می‌یابد',
      () async {
    final (res, _) = await _gen(
      "final_same_page",
      [_art(1)],
      includeToc: false,
      includeStats: false,
      template: "summary",
    );
    final sp = res["section_pages"] as List<int>;
    final ap = res["article_pages"] as List<int>;
    expect(ap[0], 2);
    expect(sp[1], 2,
        reason: "خبر کوتاه + جای خالی زیاد: جمع‌بندی در همان صفحه ۲ می‌آید");
    expect(res["pages"], 2,
        reason: "نباید برای جمع‌بندی صفحه سوم ساخته شود");
  });

  test('گزارش بدون خبر فقط جلد و جمع‌بندی در یک صفحه دارد', () async {
    final (res, bytes) = await _gen("empty", [], includeImages: false);
    expect(res["pages"], 2);
    expect(_countPages(bytes), 2);
    final sp = res["section_pages"] as List<int>;
    expect(sp, [0, 2]);
  });
}
