/// services/article_service.dart
/// سرویس اخبار - متناظر services/article_service.py + repositories/article_repository.py
/// جست‌وجوی پیشرفته با فیلترهای متعدد (متناظر search_advanced)

import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class ArticleService {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// جست‌وجوی پیشرفته اخبار - متناظر search_advanced
  Future<List<Article>> searchArticles({
    String? keyword,
    int? categoryId,
    String? status,
    List<int>? ids,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool onlyActive = true,
    int limit = 1000,
    int offset = 0,
  }) async {
    final db = await _db;
    final where = <String>[];
    final args = <Object?>[];

    if (onlyActive) where.add("a.is_active = 1");

    if (ids != null && ids.isNotEmpty) {
      where.add("a.id IN (${List.filled(ids.length, '?').join(',')})");
      args.addAll(ids);
    }

    if (keyword != null && keyword.trim().isNotEmpty) {
      final pat = "%${keyword.trim()}%";
      where.add(
          "(a.title LIKE ? OR a.summary LIKE ? OR a.content LIKE ? OR a.source_name LIKE ? OR a.keywords LIKE ? OR a.location_name LIKE ?)");
      args.addAll([pat, pat, pat, pat, pat, pat]);
    }
    if (categoryId != null) {
      where.add("a.category_id = ?");
      args.add(categoryId);
    }
    if (status != null) {
      where.add("a.status = ?");
      args.add(status);
    }
    if (dateFrom != null) {
      where.add("a.published_at >= ?");
      args.add(dbDateTime(DateTime(dateFrom.year, dateFrom.month, dateFrom.day)));
    }
    if (dateTo != null) {
      where.add("a.published_at <= ?");
      args.add(dbDateTime(
          DateTime(dateTo.year, dateTo.month, dateTo.day, 23, 59, 59)));
    }

    final sql = """
      SELECT a.*, c.name AS category_name
      FROM articles a
      LEFT JOIN categories c ON c.id = a.category_id
      ${where.isEmpty ? "" : "WHERE ${where.join(' AND ')}"}
      ORDER BY COALESCE(a.published_at, a.registered_at) DESC
      LIMIT ? OFFSET ?
    """;
    args.add(limit);
    args.add(offset);

    final rows = await db.rawQuery(sql, args);
    return rows.map(Article.fromMap).toList();
  }

  /// دریافت یک خبر بر اساس شناسه
  Future<Article?> getById(int id) async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT a.*, c.name AS category_name
      FROM articles a LEFT JOIN categories c ON c.id = a.category_id
      WHERE a.id = ?
    """, [id]);
    return rows.isEmpty ? null : Article.fromMap(rows.first);
  }

  /// افزودن خبر جدید (متناظر create_article) - برگشت شناسه یا خطا
  Future<int> addArticle(Article a, {int? userId}) async {
    // اعتبارسنجی - متناظر _validate_article_data
    if (a.title.trim().isEmpty) throw Exception("عنوان خبر الزامی است.");
    if (a.content.trim().isEmpty) throw Exception("متن خبر الزامی است.");
    if (a.title.length > 500) throw Exception("عنوان خبر نباید بیش از ۵۰۰ کاراکتر باشد.");
    if ((a.summary ?? "").length > 2000) throw Exception("خلاصه خبر نباید بیش از ۲۰۰۰ کاراکتر باشد.");

    final db = await _db;
    final now = DateTime.now();
    final id = await db.insert("articles", {
      "title": a.title.trim(),
      "summary": a.summary,
      "content": a.content,
      "source_name": a.sourceName,
      "source_url": a.sourceUrl,
      "published_at": a.publishedAt != null ? dbDateTime(a.publishedAt!) : null,
      "registered_at": dbDateTime(now),
      "category_id": a.categoryId,
      "geo_scope": a.geoScope,
      "location_name": a.locationName,
      "keywords": a.keywords,
      "image_path": a.imagePath,
      "additional_notes": a.additionalNotes,
      "status": a.status,
      "importance": a.importance,
      "user_id": userId,
      "view_count": 0,
      "is_active": 1,
      "created_at": dbDateTime(now),
      "updated_at": dbDateTime(now),
    });
    return id;
  }

  /// ویرایش خبر (متناظر update_article)
  Future<void> updateArticle(Article a) async {
    if (a.id == null) throw Exception("شناسه خبر نامعتبر است.");
    if (a.title.trim().isEmpty) throw Exception("عنوان خبر الزامی است.");
    if (a.content.trim().isEmpty) throw Exception("متن خبر الزامی است.");

    final db = await _db;
    await db.update(
      "articles",
      {
        "title": a.title.trim(),
        "summary": a.summary,
        "content": a.content,
        "source_name": a.sourceName,
        "source_url": a.sourceUrl,
        "published_at": a.publishedAt != null ? dbDateTime(a.publishedAt!) : null,
        "category_id": a.categoryId,
        "geo_scope": a.geoScope,
        "location_name": a.locationName,
        "keywords": a.keywords,
        "image_path": a.imagePath,
        "additional_notes": a.additionalNotes,
        "status": a.status,
        "importance": a.importance,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [a.id],
    );
  }

  /// حذف منطقی خبر (متناظر delete_article - soft delete)
  Future<void> deleteArticle(int id) async {
    final db = await _db;
    await db.update(
      "articles",
      {"is_active": 0, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [id],
    );
  }

  /// تغییر وضعیت خبر (متناظر review flows: approve/reject)
  Future<void> setStatus(int id, String status, {String? comment}) async {
    final db = await _db;
    await db.update(
      "articles",
      {
        "status": status,
        "review_comment": comment,
        "reviewed_at": dbDateTime(DateTime.now()),
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [id],
    );
  }

  /// ذخیره تصویر خبر در مسیر امن - متناظر _save_image
  Future<String> saveImage(String sourcePath) async {
    final dirPath = await DatabaseHelper.instance.imagesDir();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final ext = sourcePath.split(".").last.toLowerCase();
    final dest = File("$dirPath/img_$ts.$ext");
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  // ---------------- آمار داشبورد - متناظر get_dashboard_stats ----------------

  Future<Map<String, int>> getStats() async {
    final db = await _db;
    final byStatus = <String, int>{};
    for (final s in ["approved", "pending", "rejected", "draft"]) {
      final r = await db.rawQuery(
          "SELECT COUNT(*) c FROM articles WHERE is_active=1 AND status=?", [s]);
      byStatus[s] = (r.first["c"] as int?) ?? 0;
    }
    final totalR =
        await db.rawQuery("SELECT COUNT(*) c FROM articles WHERE is_active=1");
    final todayR = await db.rawQuery("""
      SELECT COUNT(*) c FROM articles WHERE is_active=1
      AND date(published_at) = date('now','localtime')
    """);
    return {
      "total": (totalR.first["c"] as int?) ?? 0,
      "approved": byStatus["approved"] ?? 0,
      "pending": byStatus["pending"] ?? 0,
      "rejected": byStatus["rejected"] ?? 0,
      "draft": byStatus["draft"] ?? 0,
      "today": (todayR.first["c"] as int?) ?? 0,
    };
  }

  /// آمار بر اساس دسته‌بندی - متناظر get_count_by_category
  Future<List<Map<String, Object?>>> countByCategory() async {
    final db = await _db;
    return await db.rawQuery("""
      SELECT COALESCE(c.name, 'بدون دسته') AS name, COUNT(*) AS count
      FROM articles a LEFT JOIN categories c ON c.id = a.category_id
      WHERE a.is_active = 1
      GROUP BY c.name ORDER BY COUNT(*) DESC
    """);
  }

  /// آمار بر اساس دسته‌بندی و وضعیت (برای نمودار پشته‌ای داشبورد)
  Future<List<Map<String, Object?>>> countByCategoryAndStatus() async {
    final db = await _db;
    return await db.rawQuery("""
      SELECT COALESCE(c.name, 'بدون دسته') AS name, a.status, COUNT(*) AS count
      FROM articles a LEFT JOIN categories c ON c.id = a.category_id
      WHERE a.is_active = 1
      GROUP BY c.name, a.status
    """);
  }

  /// روند روزانه ۳۰ روز اخیر - متناظر get_trend_by_day
  Future<List<Map<String, Object?>>> trendByDay({int days = 30}) async {
    final db = await _db;
    return await db.rawQuery("""
      SELECT date(COALESCE(published_at, registered_at)) AS day, COUNT(*) AS count
      FROM articles
      WHERE is_active=1 AND COALESCE(published_at, registered_at) >= datetime('now','localtime','-$days days')
      GROUP BY day ORDER BY day
    """);
  }

  // ---------------- دسته‌بندی‌ها - متناظر CategoryService ----------------

  Future<List<Category>> getCategories() async {
    final db = await _db;
    final rows = await db.query("categories",
        where: "is_active=1",
        orderBy: "sort_order ASC, id ASC");
    return rows.map(Category.fromMap).toList();
  }

  Future<int> addCategory(String name) async {
    final db = await _db;
    if (name.trim().isEmpty) throw Exception("نام دسته‌بندی الزامی است.");
    // جلوگیری از تکراری
    final dup = await db.query("categories",
        where: "name = ?", whereArgs: [name.trim()]);
    if (dup.isNotEmpty) throw Exception("دسته‌بندی با این نام وجود دارد.");
    final maxR = await db.rawQuery("SELECT COALESCE(MAX(sort_order),0) m FROM categories");
    return await db.insert("categories", {
      "name": name.trim(),
      "description": "دسته‌بندی ${name.trim()}",
      "sort_order": (maxR.first["m"] as int?) ?? 0,
      "is_active": 1,
      "created_at": dbDateTime(DateTime.now()),
      "updated_at": dbDateTime(DateTime.now()),
    });
  }

  /// منابع موجود (برای فیلتر/فرم)
  Future<List<String>> getSourceNames() async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT DISTINCT source_name FROM articles
      WHERE source_name IS NOT NULL AND source_name != ''
      ORDER BY source_name
    """);
    return rows.map((r) => r["source_name"] as String).toList();
  }
}
