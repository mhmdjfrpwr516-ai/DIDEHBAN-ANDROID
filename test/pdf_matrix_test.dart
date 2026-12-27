// test/pdf_matrix_test.dart
// ماتریس آزمایش مأموریت بخش ۱۴: تولید واقعی PDF در ۱۴ سناریو و بررسی خروجی
// هر سناریو یک PDF واقعی می‌سازد و در build/pdf_sample ذخیره می‌شود

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:dideban/services/pdf_service.dart';

const _outDir = "build/pdf_sample";

DidebanArticlePdf _art({
  required int i,
  String? title,
  String? summary,
  String? content,
  String? category,
  String? source,
  String? url,
  String? region,
  String? notes,
  List<Uint8List> images = const [],
  int importance = 3,
}) {
  return DidebanArticlePdf(
    title: title ?? "خبر آزمایشی شماره $i درباره پروژه‌های عمرانی خوی",
    category: category ?? "اخبار عمرانی",
    sourceName: source ?? "خبرگزاری رسمی",
    sourceUrl: url ?? "https://example.com/news/$i",
    location: "خوی",
    region: region ?? "خوی",
    keywords: "خوی، پروژه، خبر $i",
    summary: summary ?? "خلاصه خبر $i: بخشی از پروژه‌های شهرستان افتتاح شد.",
    content: content ??
        "متن کامل خبر شماره $i. پروژه‌های عمرانی شهرستان خوی با حضور مسئولان افتتاح شد.\n"
            "این طرح‌ها با هدف بهبود زیرساخت‌های شهری اجرا شده‌اند و اعتبار آن‌ها از محل اعتبارات استانی تأمین شده است.",
    notes: notes ?? "",
    importance: importance,
    publishedAt: DateTime(2025, 11, 1 + (i % 20)),
    registeredAt: DateTime(2025, 11, 2),
    images: images,
  );
}

Future<Map<String, Object?>> _run(
  String slug,
  List<DidebanArticlePdf> articles, {
  bool includeImages = true,
  bool includeStats = true,
  Map<String, int>? statusCounts,
  int minPages = 2,
  int minBytes = 8000,
}) async {
  final svc = PdfService();
  final path = "$_outDir/matrix_$slug.pdf";
  final counts = statusCounts ??
      {
        "approved": articles.length,
        "pending": 0,
        "rejected": 0,
        "draft": 0,
      };
  final result = await svc.generatePaishnameh(
    articles: articles,
    outputPath: path,
    config: const DidebanPdfConfig(
      unitName: "واحد پایش اخبار شهرستان خوی",
      organizationName: "سازمان",
      headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
      footerText: "نرم‌افزار دیده‌بان",
    ),
    reportNumber: "DID-MATRIX-$slug",
    periodStart: DateTime(2025, 11, 1),
    periodEnd: DateTime(2025, 11, 21),
    includeImages: includeImages,
    includeToc: articles.isNotEmpty,
    includeStats: includeStats,
    template: "standard",
    statusCounts: counts,
  );

  // بررسی‌های مشترک همه سناریوها
  expect(result["ok"], true, reason: slug);
  final f = File(path);
  expect(await f.exists(), true, reason: slug);
  final bytes = await f.readAsBytes();
  expect(String.fromCharCodes(bytes.take(5)), "%PDF-", reason: slug);
  expect(bytes.lengthInBytes, greaterThan(minBytes), reason: slug);
  expect(result["pages"], greaterThanOrEqualTo(minPages), reason: slug);
  final ap = result["article_pages"] as List<int>;
  expect(ap.length, articles.length, reason: slug);
  for (int i = 1; i < ap.length; i++) {
    expect(ap[i], greaterThanOrEqualTo(ap[i - 1]),
        reason: "$slug: ترتیب صفحات شروع اخبار");
  }
  final endAll = result["article_end_page"] as int;
  expect(endAll, lessThanOrEqualTo(result["pages"] as int), reason: slug);
  // صفحه شروع بخش آمار و جمع‌بندی باید معتبر و مرتب باشد (بخش ۲ مأموریت)
  // در گزارش بدون خبر، بخش آمار وجود ندارد و صفحه آن صفر می‌ماند
  if (articles.isNotEmpty) {
    final sp = result["section_pages"] as List<int>;
    expect(sp.length, 2, reason: slug);
    for (int i = 0; i < sp.length; i++) {
      expect(sp[i], greaterThanOrEqualTo(2), reason: "$slug: صفحه بخش ${i + 1}");
    }
    expect(sp[1], greaterThanOrEqualTo(sp[0]), reason: "$slug: ترتیب بخش‌ها");
  }
  return result;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = Directory(_outDir);
    if (!await dir.exists()) await dir.create(recursive: true);
  });

  // ۱) یک خبر کوتاه
  test('سناریو ۱: یک خبر کوتاه', () async {
    final r = await _run(
        "01_short_single", [_art(i: 1, content: "متن کوتاه خبر یک.")],
        minPages: 4);
    expect(r["pages"], lessThanOrEqualTo(5),
        reason: "گزارش کوچک باید متوازن و کوتاه باشد");
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۲) چهار خبر استاندارد
  test('سناریو ۲: چهار خبر استاندارد', () async {
    await _run("02_four",
        List.generate(4, (i) => _art(i: i + 1)), minPages: 5);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۳) تعداد زیاد خبر (۲۵ خبر) - فهرست چندقطعه‌ای
  test('سناریو ۳: تعداد زیاد خبر با فهرست چندقطعه‌ای', () async {
    final r = await _run("03_many",
        List.generate(25, (i) => _art(i: i + 1, content: "متن خبر $i.")),
        minPages: 8);
    // ۲۵ ردیف فهرست در ۳ قطعه (هر قطعه ۱۲ ردیف با سربرگ مستقل)
    expect(r["pages"], greaterThanOrEqualTo(8),
        reason: "فهرست ۲۵ ردیفی باید چند قطعه‌ای شود");
  }, timeout: const Timeout(Duration(minutes: 5)));

  // ۴) متن بسیار طولانی
  test('سناریو ۴: متن بسیار طولانی', () async {
    final long = List.generate(120, (p) => "پاراگراف $p: ادامه یافتن محتوای خبر "
        "با جزئیات کامل درباره پروژه‌های عمرانی، بودجه، زمان‌بندی و مسئولان مرتبط "
        "که در جلسات مختلف بررسی شده‌اند و نتایج آن‌ها در گزارش‌های قبلی نیز ثبت شده است.")
        .join("\n");
    final r = await _run("04_long_text",
        [_art(i: 1, title: "خبر با متن بسیار طولانی درباره پروژه‌های شهرستان", content: long)],
        minPages: 5);
    // متن طولانی باید بدون حذف به چند صفحه ادامه یابد
    expect(r["article_end_page"], greaterThan(1),
        reason: "خبر طولانی باید چندصفحه‌ای شود");
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۵) گزارش با تصویر
  test('سناریو ۵: گزارش با تصویر واقعی', () async {
    final logo = (await rootBundle.load("assets/images/logo_org1.png"))
        .buffer
        .asUint8List();
    await _run("05_with_image", [
      _art(i: 1, images: [logo, logo]),
    ], minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۶) گزارش بدون تصویر
  test('سناریو ۶: گزارش بدون تصویر', () async {
    await _run("06_no_image", [_art(i: 1)], includeImages: false, minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۷) توضیحات تکمیلی خالی
  test('سناریو ۷: توضیحات تکمیلی خالی', () async {
    // نباید کادر خالی ایجاد شود و نباید خطا بدهد
    await _run("07_empty_notes", [
      _art(i: 1, notes: "   "),
    ], minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۸) توضیحات تکمیلی طولانی
  test('سناریو ۸: توضیحات تکمیلی طولانی', () async {
    final notes = List.generate(
            15, (p) => "یادداشت کارشناس $p: پیگیری‌های لازم انجام شده است.")
        .join("\n");
    await _run("08_long_notes", [_art(i: 1, notes: notes)], minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۹) عنوان و آدرس طولانی
  test('سناریو ۹: عنوان و آدرس طولانی', () async {
    await _run("09_long_title", [
      _art(
        i: 1,
        title:
            "افتتاحیه رسمی مجموعه پروژه‌های زیرساختی و عمرانی شهرستان مرزی خوی با حضور جمعی از مسئولان استانی و کشوری در محل فرمانداری این شهرستان",
        url:
            "https://www.example-news-agency.ir/fa/news/1404/08/very/long/path/to/article?id=12345&section=city&cat=omrani",
      ),
    ], minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۱۰) دسته‌بندی‌ها و مناطق متعدد
  test('سناریو ۱۰: دسته‌بندی‌ها و مناطق متعدد', () async {
    final cats = List.generate(12, (i) => "دسته آزمایشی ${i + 1}");
    final regions = List.generate(10, (i) => "منطقه آزمایشی ${i + 1}");
    final arts = List.generate(14, (i) {
      final a = _art(i: i + 1, category: cats[i % 12], region: regions[i % 10]);
      return a;
    });
    final r = await _run("10_many_cats", arts, minPages: 6);
    expect(r["pages"], greaterThanOrEqualTo(6),
        reason: "جداول آماری متعدد باید متوازن توزیع شوند");
  }, timeout: const Timeout(Duration(minutes: 5)));

  // ۱۱) تعداد صفحات زیاد (۳۰ خبر با متن متوسط)
  test('سناریو ۱۱: گزارش با تعداد صفحات زیاد', () async {
    final body = List.generate(
        6,
        (p) =>
            "پاراگراف $p با جزئیات پیگیری‌های خبری شهرستان و بررسی وضعیت پروژه‌های جاری و وعده‌های مسئولان.")
        .join("\n");
    final arts = List.generate(
        30,
        (i) => _art(
            i: i + 1,
            content: "متن خبر ${i + 1}.\n$body"));
    await _run("11_many_pages", arts, minPages: 12);
  }, timeout: const Timeout(Duration(minutes: 6)));

  // ۱۲) گزارش بدون خبر
  test('سناریو ۱۲: گزارش بدون خبر', () async {
    // موتور PDF نباید crash کند؛ جلد + صفحه پایانی حداقل
    final r = await _run("12_empty", [], includeImages: false, minPages: 2);
    expect(r["pages"], lessThanOrEqualTo(4),
        reason: "گزارش خالی باید کوتاه بماند");
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۱۳) تعداد صفر در بعضی دسته‌های آماری
  test('سناریو ۱۳: تعداد صفر در برخی وضعیت‌ها و درصدها', () async {
    await _run("13_zero_counts", [_art(i: 1)],
        statusCounts: const {
          "approved": 1,
          "pending": 0,
          "rejected": 0,
          "draft": 0,
        },
        minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));

  // ۱۴) متن فارسی با لینک انگلیسی ترکیبی
  test('سناریو ۱۴: ترکیب متن فارسی و لینک انگلیسی', () async {
    await _run("14_mixed_bidi", [
      _art(
        i: 1,
        content: "بر اساس گزارش منتشرشده در https://www.example.ir/news/2025 "
            "وضعیت پروژه‌ها مثبت ارزیابی شده است. همچنین در نشریه between "
            "ASCII و فارسی ترکیب بدون مشکل نمایش داده می‌شود.\n"
            "لینک دوم: https://telegram.me/dideban_channel برای پیگیری.",
        url: "https://eitaa.com/dideban_news",
        source: "کانال Eitaa",
      ),
    ], minPages: 4);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
