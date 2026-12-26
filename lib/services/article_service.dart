/// services/article_service.dart
/// سرویس اخبار - متناظر services/article_service.py + repositories/article_repository.py
/// جست‌وجوی پیشرفته با فیلترهای متعدد (متناظر search_advanced)

import '../core/data_bus.dart';
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class ArticleService {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// جست‌وجوی پیشرفته اخبار - متناظر search_advanced (شامل منطقه و منبع)
  Future<List<Article>> searchArticles({
    String? keyword,
    int? categoryId,
    int? regionId,
    String? status,
    bool? onlyImportant,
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
      // جست‌وجو در متن کامل: عنوان، خلاصه، متن، منبع، کلیدواژه، منطقه
      where.add(
          "(a.title LIKE ? OR a.summary LIKE ? OR a.content LIKE ? OR a.source_name LIKE ? OR a.keywords LIKE ? OR a.location_name LIKE ? OR g.name LIKE ?)");
      args.addAll([pat, pat, pat, pat, pat, pat, pat]);
    }
    if (categoryId != null) {
      where.add("a.category_id = ?");
      args.add(categoryId);
    }
    if (regionId != null) {
      where.add("a.region_id = ?");
      args.add(regionId);
    }
    if (status != null) {
      where.add("a.status = ?");
      args.add(status);
    }
    if (onlyImportant != null) {
      where.add("a.is_important = ?");
      args.add(onlyImportant ? 1 : 0);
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
      SELECT a.*, c.name AS category_name, g.name AS region_name
      FROM articles a
      LEFT JOIN categories c ON c.id = a.category_id
      LEFT JOIN regions g ON g.id = a.region_id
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
      SELECT a.*, c.name AS category_name, g.name AS region_name
      FROM articles a
      LEFT JOIN categories c ON c.id = a.category_id
      LEFT JOIN regions g ON g.id = a.region_id
      WHERE a.id = ?
    """, [id]);
    return rows.isEmpty ? null : Article.fromMap(rows.first);
  }

  /// افزایش شمارش مشاهده
  Future<void> incrementView(int id) async {
    final db = await _db;
    await db.rawUpdate(
        "UPDATE articles SET view_count = COALESCE(view_count,0) + 1 WHERE id = ?", [id]);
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
      "source_id": a.sourceId,
      "source_url": a.sourceUrl,
      "published_at": a.publishedAt != null ? dbDateTime(a.publishedAt!) : null,
      "registered_at": dbDateTime(now),
      "category_id": a.categoryId,
      "geo_scope": a.geoScope,
      "location_name": a.locationName,
      "region_id": a.regionId,
      "keywords": a.keywords,
      "image_path": a.imagePath,
      "additional_notes": a.additionalNotes,
      "internal_notes": a.internalNotes,
      "status": a.status,
      "importance": a.importance,
      "is_important": a.isImportant ? 1 : 0,
      "user_id": userId,
      "view_count": 0,
      "is_active": 1,
      "created_at": dbDateTime(now),
      "updated_at": dbDateTime(now),
    });
    notifyDataChanged();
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
        "source_id": a.sourceId,
        "source_url": a.sourceUrl,
        "published_at": a.publishedAt != null ? dbDateTime(a.publishedAt!) : null,
        "category_id": a.categoryId,
        "geo_scope": a.geoScope,
        "location_name": a.locationName,
        "region_id": a.regionId,
        "keywords": a.keywords,
        "image_path": a.imagePath,
        "additional_notes": a.additionalNotes,
        "internal_notes": a.internalNotes,
        "status": a.status,
        "importance": a.importance,
        "is_important": a.isImportant ? 1 : 0,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [a.id],
    );
    notifyDataChanged();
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
    notifyDataChanged();
  }

  /// تغییر وضعیت خبر (متناظر review flows: approve/reject)
  Future<void> setStatus(int id, String status,
      {String? comment, int? reviewerId}) async {
    final db = await _db;
    await db.update(
      "articles",
      {
        "status": status,
        "review_comment": comment,
        "reviewer_id": reviewerId,
        "reviewed_at": dbDateTime(DateTime.now()),
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [id],
    );
    notifyDataChanged();
  }

  /// علامت‌گذاری/حذف علامت خبر مهم
  Future<void> toggleImportant(int id, bool important) async {
    final db = await _db;
    await db.update(
      "articles",
      {"is_important": important ? 1 : 0, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [id],
    );
    notifyDataChanged();
  }

  /// ذخیره یادداشت داخلی خبر (بدون تغییر سایر فیلدها)
  Future<void> saveInternalNotes(int id, String? notes) async {
    final db = await _db;
    await db.update(
      "articles",
      {"internal_notes": notes, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [id],
    );
  }

  /// ذخیره تصویر خبر در مسیر امن - متناظر _save_image
  Future<String> saveImage(String sourcePath) async {
    final dirPath = await DatabaseHelper.instance.imagesDir();
    final ts = DateTime.now().microsecondsSinceEpoch;
    final ext = sourcePath.split(".").last.toLowerCase();
    final dest = File("$dirPath/img_$ts.$ext");
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  /// ذخیره لوگوی منبع در مسیر امن
  Future<String> saveLogo(String sourcePath) async {
    final dirPath = await DatabaseHelper.instance.logosDir();
    final ts = DateTime.now().microsecondsSinceEpoch;
    final ext = sourcePath.split(".").last.toLowerCase();
    final dest = File("$dirPath/logo_$ts.$ext");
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
    final importantR = await db.rawQuery(
        "SELECT COUNT(*) c FROM articles WHERE is_active=1 AND is_important=1");
    final reportsR = await db.rawQuery("SELECT COUNT(*) c FROM reports WHERE is_active=1");
    return {
      "total": (totalR.first["c"] as int?) ?? 0,
      "approved": byStatus["approved"] ?? 0,
      "pending": byStatus["pending"] ?? 0,
      "rejected": byStatus["rejected"] ?? 0,
      "draft": byStatus["draft"] ?? 0,
      "today": (todayR.first["c"] as int?) ?? 0,
      "important": (importantR.first["c"] as int?) ?? 0,
      "reports": (reportsR.first["c"] as int?) ?? 0,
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

  /// آمار بر اساس منطقه - مبنای نمودار تفکیک جغرافیایی
  Future<List<Map<String, Object?>>> countByRegion() async {
    final db = await _db;
    return await db.rawQuery("""
      SELECT COALESCE(g.name, 'بدون منطقه') AS name, COUNT(*) AS count
      FROM articles a LEFT JOIN regions g ON g.id = a.region_id
      WHERE a.is_active = 1
      GROUP BY g.name ORDER BY COUNT(*) DESC
    """);
  }

  /// فراوانی منابع - متناظر source_frequency
  Future<List<Map<String, Object?>>> sourceFrequency({int limit = 20}) async {
    final db = await _db;
    return await db.rawQuery("""
      SELECT COALESCE(a.source_name, '—') AS name, COUNT(*) AS count
      FROM articles a
      WHERE a.is_active = 1
      GROUP BY a.source_name ORDER BY COUNT(*) DESC LIMIT ?
    """, [limit]);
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

  Future<List<Category>> getCategories({bool onlyActive = true}) async {
    final db = await _db;
    final rows = await db.query("categories",
        where: onlyActive ? "is_active=1" : null,
        orderBy: "sort_order ASC, id ASC");
    return rows.map(Category.fromMap).toList();
  }

  Future<int> addCategory(String name) async {
    final db = await _db;
    if (name.trim().isEmpty) throw Exception("نام دسته‌بندی الزامی است.");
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

  Future<void> updateCategory(int id, String name, {String? description}) async {
    final db = await _db;
    if (name.trim().isEmpty) throw Exception("نام دسته‌بندی الزامی است.");
    final dup = await db.query("categories",
        where: "name = ? AND id != ?", whereArgs: [name.trim(), id]);
    if (dup.isNotEmpty) throw Exception("دسته‌بندی با این نام وجود دارد.");
    await db.update(
      "categories",
      {
        "name": name.trim(),
        "description": description ?? "دسته‌بندی ${name.trim()}",
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [id],
    );
  }

  /// حذف دسته‌بندی - اگر خبری از آن استفاده می‌کند خطا می‌دهد
  Future<void> deleteCategory(int id) async {
    final db = await _db;
    final used = await db.query("articles",
        where: "category_id = ? AND is_active=1", whereArgs: [id]);
    if (used.isNotEmpty) {
      throw Exception("این دسته‌بندی در ${used.length} خبر استفاده شده و قابل حذف نیست.");
    }
    await db.delete("categories", where: "id = ?", whereArgs: [id]);
  }

  /// شمارش اخبار هر دسته
  Future<Map<int, int>> categoryUsageCounts() async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT category_id, COUNT(*) c FROM articles
      WHERE is_active=1 AND category_id IS NOT NULL
      GROUP BY category_id
    """);
    return {for (final r in rows) r["category_id"] as int: (r["c"] as int?) ?? 0};
  }
}
