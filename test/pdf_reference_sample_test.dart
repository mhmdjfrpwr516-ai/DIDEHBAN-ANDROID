// test/pdf_reference_sample_test.dart
// بازتولید نمونه مرجع APK 2.2.2 (گزارش DID-1405-10-002 با ۸ خبر، بدون آمار)
// با موتور اصلاح‌شده تا خروجی قبل/بعد مستقیماً قابل مقایسه باشد.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dideban/services/pdf_service.dart';

DidebanArticlePdf _news({
  required String title,
  required String category,
  required String content,
  required String url,
  required DateTime registeredAt,
}) =>
    DidebanArticlePdf(
      title: title,
      category: category,
      sourceName: "آذربخش",
      sourceUrl: url,
      location: "خوی",
      region: "خوی",
      keywords: "خوی",
      summary: "",
      content: content,
      notes: "",
      importance: 3,
      publishedAt: DateTime(2026, 12, 28),
      registeredAt: registeredAt,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('نمونه مرجع ۸ خبری بدون آمار (مثل PDF نسخه ۲.۲.۲)', () async {
    final day = DateTime(2026, 12, 28);
    final articles = [
      _news(
        title: "با ورود سامانه بارشی، هوای خوی امروز بهتر می‌شود",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 28, 11, 24),
        url: "https://t.me/AzarBakhish_ir/346342",
        content:
            "به گفته معاون محیط زیست انسانی آذربایجان‌غربی، پیش‌بینی می‌شود امروز دوشنبه هفتم دی‌ماه، با آغاز فعالیت سامانه بارشی، کیفیت هوای خوی بهتر شود.\n"
            "شاخص لحظه‌ای کیفیت هوای خوی ساعت ۱۸ یکشنبه ششم دی‌ماه ۱۱۳ ثبت شد و در آن ساعت برای گروه‌های حساس ناسالم بود.",
      ),
      _news(
        title: "تجمع خونخواهی امام شهید مردم خوی",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 28, 11, 24),
        url: "https://t.me/AzarBakhish_ir/346356",
        content:
            "از میدان «ولیعصر»عج به سمت اداره راهنمایی رانندگی\nدوشنبه ۷ دی ماه\nساعت ۹ شب\nمیزخدمت:\nصنعت معدن و تجارت\nامور مالیاتی",
      ),
      _news(
        title: "مرمت بازار تاریخی قاپان خوی به ۴۰ درصد رسید",
        category: "اخبار عمرانی",
        registeredAt: DateTime(2026, 12, 28, 11, 47),
        url: "https://t.me/AzarBakhish_ir/346371",
        content:
            "سرپرست سازمان عمران و بازآفرینی فضاهای شهری شهرداری خوی از پیشرفت ۴۰ درصدی عملیات مرمت، کف‌سازی و بهسازی بازار تاریخی قاپان خبر داد و گفت: این پروژه با اعتبار ۳۰ میلیارد ریال با هدف حفظ هویت تاریخی، ساماندهی بافت مرکزی شهر و توسعه گردشگری در حال اجراست.",
      ),
      _news(
        title: "مراسم ازدواج آسان ۲۵ زوج در خوی برگزار می‌شود",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 28, 22, 38),
        url: "https://t.me/AzarBakhish_ir/346388",
        content:
            "فرماندار ویژه خوی از برنامه‌ریزی برای برگزاری مراسم ازدواج آسان ۲۵ زوج جوان با حضور مردم خبر داد و گفت: خطبه عقد این زوج‌ها توسط امام جمعه خوی قرائت خواهد شد.\n"
            "علائی بر برگزاری مراسم به دور از تشریفات و هزینه‌های سنگین و مشارکت دستگاه‌های اجرایی و مجموعه‌های مردمی تأکید کرد.",
      ),
      _news(
        title: "۶۰ هزار تماس مزاحم با آتش‌نشانی خوی ثبت شد",
        category: "اخبار حوادث",
        registeredAt: DateTime(2026, 12, 28, 22, 38),
        url: "https://t.me/AzarBakhish_ir/346396",
        content:
            "رئیس سازمان آتش‌نشانی خوی از ثبت بیش از ۶۰ هزار تماس مزاحم با سامانه ۱۲۵ در ۹ ماه نخست امسال خبر داد و هشدار داد: این تماس‌ها با اختلال در امدادرسانی، فرصت طلایی نجات جان شهروندان را به خطر می‌اندازند.",
      ),
      _news(
        title: "پلیس راه درباره لغزندگی جاده‌های آذربایجان‌غربی هشدار داد",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 28, 22, 38),
        url: "https://t.me/AzarBakhish_ir/346397",
        content:
            "رئیس پلیس راه آذربایجان‌غربی اعلام کرد تردد در چند محور استان از جمله مسیر سلماس–خوی در محدوده قره‌تپه و مسیر ارومیه–سلماس در گردنه قوشچی فقط با زنجیرچرخ امکان‌پذیر است.\n"
            "او از شهروندان خواست سفرهای غیرضروری را تا بهبود شرایط جوی به تعویق بیندازند.",
      ),
      _news(
        title: "بارش برف در شهرستان خوی",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 28, 22, 38),
        url: "https://t.me/AzarBakhish_ir/346399",
        content: "بارش برف در شهرستان خوی",
      ),
      _news(
        title: "مدارس خوی همچنان حضوری است",
        category: "اخبار شهرستان",
        registeredAt: DateTime(2026, 12, 29, 0, 16),
        url: "https://t.me/AzarBakhish_ir/346401",
        content: "مدارس خوی همچنان حضوری است",
      ),
    ];

    final outPath = "build/pdf_sample/paishname_reference_8news_fixed.pdf";
    final res = await PdfService().generatePaishnameh(
      articles: articles,
      outputPath: outPath,
      config: const DidebanPdfConfig(
        unitName: "واحد پایش اخبار شهرستان خوی",
        organizationName: "سازمان",
        headerText: "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
        footerText: "نرم‌افزار دیده‌بان",
        includeIranianFlag: true,
      ),
      reportNumber: "DID-1405-10-002",
      periodStart: day,
      periodEnd: day.add(const Duration(days: 1)),
      includeImages: false,
      includeToc: true,
      includeStats: false,
      template: "standard",
      statusCounts: const {
        "approved": 8,
        "pending": 0,
        "rejected": 0,
        "draft": 0,
      },
    );
    expect(res["ok"], true);
    expect(await File(outPath).exists(), true);
    // آمار خاموش است: صفحه آمار وجود ندارد ولی صفحه جمع‌بندی ثبت شده است
    final sections = res["section_pages"] as List<int>;
    expect(sections[0], 0);
    // با بلوک یکپارچه جمع‌بندی، صفحه ششمِ نیمه‌خالی حذف و جمع‌بندی در همان
    // صفحه خبر ۸ (صفحه ۵) جا می‌شود: جلد، فهرست+خبر۱، خبر۲+۳+۴، خبر۵+۶+۷،
    // خبر۸+جمع‌بندی
    expect(sections[1], 5);
    expect(res["pages"], 5);
    expect(res["article_pages"], [2, 3, 3, 3, 4, 4, 4, 5]);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
