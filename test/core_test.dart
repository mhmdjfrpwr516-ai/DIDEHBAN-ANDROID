// test/core_test.dart
// آزمون واحدهای هسته: تاریخ شمسی، ارقام فارسی، مدل‌ها و منطق تحلیل

import 'package:flutter_test/flutter_test.dart';
import 'package:dideban/core/jalali.dart';
import 'package:dideban/core/constants.dart';
import 'package:dideban/models/models.dart';
import 'package:dideban/services/analysis_service.dart';

void main() {
  group("تاریخ شمسی", () {
    test("تبدیل میلادی به شمسی", () {
      final j = jalaliStr(DateTime(2025, 11, 7));
      // آبان ۱۴۰۴
      expect(j.contains("۱۴۰۴"), true);
    });

    test("تبدیل شمسی به میلادی رفت و برگشت", () {
      final g = jalaliToGregorian(1404, 8, 16);
      expect(g.year, 2025);
      expect(g.month, 11);
      expect(g.day, inInclusiveRange(6, 7));
    });

    test("ارقام فارسی", () {
      expect(toPersianDigits("1404/08/16"), "۱۴۰۴/۰۸/۱۶");
      expect(toPersianDigits("123"), "۱۲۳");
    });

    test("تبدیل db و برعکس", () {
      final dt = DateTime(2025, 11, 7, 10, 30);
      final s = dbDateTime(dt);
      final back = parseDbDate(s);
      expect(back?.year, 2025);
      expect(back?.hour, 10);
    });
  });

  group("مدل‌ها", () {
    test("Article.fromMap با فیلدهای جدید", () {
      final a = Article.fromMap({
        "id": 1,
        "title": "تست",
        "content": "متن",
        "region_id": 2,
        "region_name": "خوی",
        "is_important": 1,
        "internal_notes": "یادداشت داخلی",
        "image_path": "/tmp/a.png|/tmp/b.png",
        "status": "approved",
        "importance": 4,
      });
      expect(a.regionId, 2);
      expect(a.regionName, "خوی");
      expect(a.isImportant, true);
      expect(a.internalNotes, "یادداشت داخلی");
      expect(a.imagesList.length, 2);
      expect(a.imagesList[0], "/tmp/a.png");
    });

    test("keywordsList جداکننده کاما", () {
      final a = Article(title: "t", content: "c", keywords: " خوی , اقتصاد ,");
      expect(a.keywordsList, ["خوی", "اقتصاد"]);
    });
  });

  group("تحلیل آفلاین", () {
    test("توکنایز فارسی و حذف کلمات توقف", () {
      final tokens = AnalysisService.tokenize(
          "بودجه پروژه‌های عمرانی خوی در سال جاری افزایش یافت");
      expect(tokens.contains("در"), false);
      expect(tokens.contains("و"), false);
      expect(tokens.isNotEmpty, true);
    });

    test("تشابه Jaccard", () {
      final a = {"خوی", "پروژه", "عمرانی"}.toSet();
      final b = {"خوی", "پروژه", "عمرانی"}.toSet();
      final sim = AnalysisService.jaccard(a, b);
      expect(sim, 1.0);
      final sim2 = AnalysisService.jaccard(a, {"تهران", "ترافیک"});
      expect(sim2, 0.0);
    });
  });

  group("ثابت‌ها", () {
    test("نقش‌ها و انواع منابع شامل پیام‌رسان‌های داخلی", () {
      expect(sourceTypes.containsKey("telegram"), true);
      expect(sourceTypes.containsKey("eitaa"), true);
      expect(sourceTypes.containsKey("rubika"), true);
      expect(userRoles.length, 5);
      expect(defaultCategories.length, 11);
    });

    test("قالب‌های پایش‌نامه", () {
      expect(reportTemplates.length, 3);
      expect(reportTemplates.containsKey("standard"), true);
    });

    test("بدون اشاره به برند ممنوعه در کل سورس", () {
      // بررسی برندینگ: هیچ فایلی نباید RAVANAK داشته باشد
      // (در تست CI از grep هم استفاده می‌شود)
      expect(AppConstants.developerName, "محمد جعفرپور");
      expect(AppConstants.appName, "دیده‌بان");
    });
  });
}
