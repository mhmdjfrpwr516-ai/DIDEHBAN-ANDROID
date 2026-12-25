/// services/report_service.dart
/// سرویس تولید پایش‌نامه - متناظر services/report_service.py
/// شامل منطق فیلتر تاریخ، شماره‌گذاری DID-YYYY-MM-NNN، تاریخچه و حذف

import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';
import 'article_service.dart';

class ReportService {
  final ArticleService _articleSvc = ArticleService();
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// پیش‌نمایش اخبار در بازه تاریخ - متناظر preview_articles_by_date
  /// به‌صورت پیش‌فرض فقط اخبار تأییدشده، مرتب بر اساس تاریخ انتشار
  Future<List<Article>> previewArticlesByDate({
    DateTime? periodStart,
    DateTime? periodEnd,
    int? categoryId,
    bool onlyApproved = true,
  }) async {
    final articles = await _articleSvc.searchArticles(
      categoryId: categoryId,
      status: onlyApproved ? "approved" : null,
      dateFrom: periodStart,
      dateTo: periodEnd,
      onlyActive: true,
      limit: 1000,
    );
    // مرتب‌سازی بر اساس تاریخ انتشار صعودی (متناظر sort در ویندوز)
    articles.sort((a, b) =>
        (a.publishedAt ?? a.registeredAt ?? DateTime(2000))
            .compareTo(b.publishedAt ?? b.registeredAt ?? DateTime(2000)));
    return articles;
  }

  /// تولید شماره گزارش - متناظر _generate_report_number (DID-YYYY-MM-NNN)
  Future<String> generateReportNumber(DateTime targetDate) async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT COUNT(*) c FROM reports
      WHERE is_active = 1
      AND strftime('%Y', report_date) = ?
      AND strftime('%m', report_date) = ?
    """, [
      targetDate.year.toString().padLeft(4, '0'),
      targetDate.month.toString().padLeft(2, '0'),
    ]);
    final seq = ((rows.first["c"] as int?) ?? 0) + 1;
    return "DID-${targetDate.year.toString().padLeft(4, '0')}-${targetDate.month.toString().padLeft(2, '0')}-${seq.toString().padLeft(3, '0')}";
  }

  /// تولید پایش‌نامه - متناظر generate_report
  /// ذخیره رکورد + رابط اخبار + تولید PDF + برگشت مسیر فایل
  Future<Map<String, Object?>> generateReport({
    required int? userId,
    required List<int> articleIds,
    required String reportTitle,
    DateTime? periodStart,
    DateTime? periodEnd,
    String? reportNumber,
    bool includeImages = true,
    bool includeToc = true,
    bool includeStats = true,
    String? unitName,
  }) async {
    final db = await _db;
    final today = DateTime.now();

    // اعتبارسنجی بازه - متناظر validate
    if (periodStart != null &&
        periodEnd != null &&
        periodStart.isAfter(periodEnd)) {
      throw Exception("تاریخ شروع نمی‌تواند بعد از تاریخ پایان باشد.");
    }

    // دریافت اخبار انتخاب‌شده و اعمال فیلترها (متناظر منطق article_ids)
    final List<Article> articles = [];
    for (final aid in articleIds) {
      final a = await _articleSvc.getById(aid);
      if (a == null) continue;
      if (a.status != "approved") continue; // فقط تأییدشده
      if (periodStart != null &&
          a.publishedAt != null &&
          a.publishedAt!.isBefore(
              DateTime(periodStart.year, periodStart.month, periodStart.day))) {
        continue;
      }
      if (periodEnd != null &&
          a.publishedAt != null &&
          a.publishedAt!.isAfter(DateTime(
              periodEnd.year, periodEnd.month, periodEnd.day, 23, 59, 59))) {
        continue;
      }
      articles.add(a);
    }

    if (articles.isEmpty) {
      throw Exception(
          "هیچ خبر معتبری برای تولید گزارش یافت نشد. بازه تاریخ یا اخبار انتخاب‌شده را بررسی کنید.");
    }

    // شماره گزارش
    final number = reportNumber ??
        await generateReportNumber(today);

    // ایجاد رکورد گزارش
    final reportId = await db.insert("reports", {
      "title": reportTitle,
      "report_number": number,
      "report_date": dbDate(today),
      "period_start": periodStart != null ? dbDate(periodStart) : null,
      "period_end": periodEnd != null ? dbDate(periodEnd) : null,
      "unit_name": unitName,
      "description": "گزارش شامل ${articles.length} خبر",
      "include_image": includeImages ? 1 : 0,
      "include_toc": includeToc ? 1 : 0,
      "include_stats": includeStats ? 1 : 0,
      "user_id": userId,
      "generated_at": dbDateTime(today),
      "is_active": 1,
      "created_at": dbDateTime(today),
      "updated_at": dbDateTime(today),
    });

    // افزودن اخبار به رابط (متناظر add_article با ترتیب)
    for (int i = 0; i < articles.length; i++) {
      await db.insert("report_articles", {
        "report_id": reportId,
        "article_id": articles[i].id!,
        "order": i + 1,
        "included_image": includeImages ? 1 : 0,
        "created_at": dbDateTime(today),
      });
    }

    return {
      "report_id": reportId,
      "report_number": number,
      "articles": articles,
      "articles_count": articles.length,
    };
  }

  /// به‌روزرسانی مسیر PDF پس از تولید فایل
  Future<void> setPdfPath(int reportId, String path) async {
    final db = await _db;
    await db.update(
      "reports",
      {"pdf_path": path, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [reportId],
    );
  }

  /// تاریخچه پایش‌نامه‌ها - متناظر get_history_items
  Future<List<Report>> getHistory({int limit = 100}) async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT r.*, (SELECT COUNT(*) FROM report_articles ra
                   WHERE ra.report_id = r.id) AS articles_count
      FROM reports r
      WHERE r.is_active = 1
      ORDER BY r.generated_at DESC
      LIMIT ?
    """, [limit]);
    return rows.map(Report.fromMap).toList();
  }

  /// حذف پایش‌نامه - متناظر delete_report (حذف رکورد + فایل)
  Future<void> deleteReport(int reportId) async {
    final db = await _db;
    final rows = await db.query("reports", where: "id = ?", whereArgs: [reportId]);
    if (rows.isEmpty) return;
    final path = rows.first["pdf_path"] as String?;
    if (path != null) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await db.update(
      "reports",
      {"is_active": 0, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [reportId],
    );
  }
}
