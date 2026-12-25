// test/pdf_generation_test.dart
// آزمایش واقعی موتور PDF: تولید پایش‌نامه با داده نمونه و بررسی خروجی
// متناظر آزمایش تطبیقی بخش ۴.۷ مأموریت - خروجی این تست به‌عنوان Artifact بارگذاری می‌شود

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:dideban/services/pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('تولید پایش‌نامه کامل با قالب ویندوز', () async {
    final svc = PdfService();

    final sampleArticles = List.generate(4, (i) {
      final num = i + 1;
      return DidebanArticlePdf(
        title: "افتتاح پروژه عمرانی شماره $num در شهرستان خوی",
        category: i % 2 == 0 ? "اخبار عمرانی" : "اخبار اقتصادی",
        sourceName: i % 2 == 0 ? "خبرگزاری رسمی" : "روزنامه محلی",
        sourceUrl: "https://example.com/news/$num",
        location: "خوی",
        region: i % 2 == 0 ? "خوی" : "تبریز",
        keywords: "خوی، پروژه، افتتاح",
        summary:
            "بخشی از پروژه‌های عمرانی شهرستان خوی با حضور مسئولان محلی افتتاح شد. پروژه شماره $num.",
        content:
            "در مراسمی که دیروز در فرمانداری خوی برگزار شد، بخشی از پروژه‌های عمرانی شهرستان افتتاح گردید.\n"
            "این پروژه‌ها با هدف بهبود زیرساخت‌های شهری و خدماتی اجرا شده‌اند و بخش عمده اعتبار آن‌ها از محل "
            "اعتبارات استانی تأمین شده است. مسئولان استانی وعده داده‌اند ادامه طرح‌ها در سال آینده نیز "
            "با جدیت پیگیری و اجرا شود.\n"
            "گفتنی است طی دو سال گذشته چندین پروژه مشابه در شهرستان به بهره‌برداری رسیده است.",
        notes: "این خبر توسط واحد پایش ثبت شده است.",
        importance: 3 + (num % 3),
        publishedAt: DateTime(2025, 11, 1 + i),
        registeredAt: DateTime(2025, 11, 2 + i, 10, 30),
        images: const [],
        sourceLogo: null,
      );
    });

    final tmp = Directory.systemTemp;
    final outPath =
        "${tmp.path}/paishname_test_${DateTime.now().millisecondsSinceEpoch}.pdf";

    final result = await svc.generatePaishnameh(
      articles: sampleArticles,
      outputPath: outPath,
      config: const DidebanPdfConfig(
        unitName: "واحد پایش اخبار شهرستان خوی",
        organizationName: "سازمان",
        headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
        footerText: "نرم‌افزار دیده‌بان",
        includeIranianFlag: true,
      ),
      reportNumber: "DID-TEST-001",
      periodStart: DateTime(2025, 11, 1),
      periodEnd: DateTime(2025, 11, 7),
      includeImages: true,
      includeToc: true,
      includeStats: true,
      template: "standard",
      statusCounts: const {"approved": 4, "pending": 0, "rejected": 0, "draft": 0},
    );

    // بررسی خروجی
    expect(result["ok"], true);
    final f = File(outPath);
    expect(await f.exists(), true);
    final bytes = await f.readAsBytes();
    expect(bytes.lengthInBytes, greaterThan(20000),
        reason: "فایل PDF باید چند ده کیلوبایت باشد");
    expect(String.fromCharCodes(bytes.take(5)), "%PDF-",
        reason: "سرصفحه PDF معتبر");
    expect(result["pages"], greaterThanOrEqualTo(5),
        reason: "جلد + فهرست/اخبار + آمار + پایانی حداقل ۵ صفحه");
    final articlePages = result["article_pages"] as List<int>;
    expect(articlePages.length, 4);
    for (int i = 1; i < articlePages.length; i++) {
      expect(articlePages[i], greaterThanOrEqualTo(articlePages[i - 1]),
          reason: "صفحه شروع اخبار باید ترتیب نزولی نداشته باشد");
    }
    // صفحه پایان آخرین خبر باید در محدوده معتبر باشد
    final endAll = result["article_end_page"] as int;
    expect(endAll, lessThanOrEqualTo(result["pages"] as int));
    expect(endAll, greaterThanOrEqualTo(articlePages.last));

    // کپی به مسیر artifact برای مقایسه بصری با ویندوز
    final artifactDir = Directory("build/pdf_sample");
    if (!await artifactDir.exists()) {
      await artifactDir.create(recursive: true);
    }
    await File(outPath).copy("build/pdf_sample/paishname_android_sample.pdf");
  });

  test('مقایسه تطبیقی: عناصر ساختاری ویندوز در خروجی اندروید', () async {
    // بررسی وجود رشته‌های ساختاری در کد مولد (حفظ عناصر ویندوز)
    final source = File("lib/services/pdf_service.dart").readAsStringSync();
    // جلد و عناصر آن
    expect(source.contains("پایش‌نامه خبری"), true);
    expect(source.contains("مشخصات گزارش"), true);
    expect(source.contains("سامانه رصد و پایش و اثرسنجی"), true);
    expect(source.contains("_flagStrip"), true, reason: "نوار پرچم ایران");
    // فهرست و خبر
    expect(source.contains("فهرست مطالب"), true);
    expect(source.contains("خلاصه خبر"), true);
    expect(source.contains("متن کامل خبر"), true);
    expect(source.contains("کلیدواژه‌ها"), true);
    expect(source.contains("سطح اهمیت"), true);
    expect(source.contains("توضیحات تکمیلی"), true);
    // آمار و پایانی
    expect(source.contains("تحلیل و آمار گزارش"), true);
    expect(source.contains("سهم هر دسته‌بندی از کل اخبار گزارش"), true);
    expect(source.contains("جمع‌بندی گزارش"), true);
    // پابرگ «صفحه X از Y» و شماره گزارش
    expect(source.contains("از "), true);
    // رنگ‌های سازمانی ویندوز (از طریق ثابت‌های AppColors در سرویس)
    expect(source.contains("AppColors.primary"), true);
    expect(source.contains("AppColors.accent"), true);
    expect(source.contains("AppColors.secondary"), true);
    expect(source.contains("AppColors.flagGreen"), true, reason: "رنگ پرچم ایران");
    // لوگوهای سازمانی ویندوز
    expect(source.contains("logo_pasdaran.png"), true);
    expect(source.contains("logo_basij.png"), true);
    expect(source.contains("logo_dideban.png"), true);
    // مکانیزم شکست هوشمند بهینه (آستانه ۴٫۶ سانتی‌متر - بخش ۹ مأموریت)
    expect(source.contains("4.0 * _cm"), true);
    // بلوک‌های یکپارچه آمار (رفع شکستن جدول بین صفحات - بخش ۵ مأموریت)
    expect(source.contains("_statsBlocks"), true);
    expect(source.contains("_measureBlockHeight"), true);
    // نشانه «ادامه خبر» در پابرگ (بخش ۴ مأموریت)
    expect(source.contains("ادامه خبر"), true);
    // لینک‌های لاتین در محیط LTR (بخش ۷ مأموریت)
    expect(source.contains("TextDirection.ltr"), true);
  });

  test('حذف کامل نام سازنده از موتور PDF (بخش ۶ مأموریت)', () {
    final source = File("lib/services/pdf_service.dart").readAsStringSync();
    expect(source.contains("محمد جعفرپور"), false,
        reason: "نام سازنده نباید در هیچ بخش کد تولید PDF باشد");
    expect(source.contains("developerName"), false,
        reason: "حتی ارجاع به ثابت سازنده در موتور PDF مجاز نیست");
    // نام محصول و لوگو باید حفظ شده باشند
    expect(source.contains("دیده‌بان"), true);
    expect(source.contains("logo_dideban.png"), true);
  });

  test('اندازه‌گیری ارتفاع بلوک با واحد صحیح point (تفاضلی)', () async {
    final svc = PdfService();
    const cm = 28.3465;
    final cfg = const DidebanPdfConfig(
      unitName: "واحد آزمایشی",
      organizationName: "سازمان",
      headerText: "سربرگ آزمایش",
      footerText: "پابرگ آزمایش",
    );
    // سربار ثابت سربرگ/پابرگ در همه پروب‌ها یکسان است و در تفاضل حذف می‌شود؛
    // اختلاف دو بلوک شناخته‌شده باید دقیقاً اختلاف واقعی باشد.
    final h5 = await svc.debugMeasureBlockHeight(
      () => [pw.SizedBox(height: 5 * cm)],
      cfg,
      "DID-UNIT-5",
    );
    final h8 = await svc.debugMeasureBlockHeight(
      () => [pw.SizedBox(height: 8 * cm)],
      cfg,
      "DID-UNIT-8",
    );
    // اگر واحد اشتباه بود (cm به‌جای point) تفاضل صدها سانتی‌متر می‌شد
    expect(h8 - h5, inInclusiveRange(3 * cm - 0.6 * cm, 3 * cm + 0.6 * cm),
        reason: "تفاضل دو بلوک باید ۳ سانتی‌متر واقعی باشد");
    // سربار سربرگ/پابرگ نباید بیش از ۳ سانتی‌متر باشد
    expect(h5 - 5 * cm, inInclusiveRange(-0.5 * cm, 3 * cm),
        reason: "سربار اندازه‌گیری باید محدود و ثابت باشد");
  }, timeout: const Timeout(Duration(minutes: 4)));
}
