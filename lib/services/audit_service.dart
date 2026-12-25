/// services/audit_service.dart
/// سرویس حسابرسی - متناظر core/audit.py نسخه ویندوز
/// ثبت عملیات کاربران برای پیگیری و شفافیت

import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class AuditService {
  Future<Database> get _db => DatabaseHelper.instance.database;

  /// ثبت یک رکورد حسابرسی
  Future<void> log({
    int? userId,
    String? username,
    required String action,
    String? entityType,
    int? entityId,
    String? description,
  }) async {
    try {
      final db = await _db;
      await db.insert("audit_log", {
        "user_id": userId,
        "username": username,
        "action": action,
        "entity_type": entityType,
        "entity_id": entityId,
        "description": description,
        "created_at": dbDateTime(DateTime.now()),
      });
    } catch (_) {
      // حسابرسی نباید مانع عملکرد اصلی شود
    }
  }

  /// فهرست رکوردهای حسابرسی با فیلتر
  Future<List<AuditLog>> getLogs({String? action, int limit = 200}) async {
    final db = await _db;
    final rows = action == null || action.isEmpty
        ? await db.query("audit_log", orderBy: "id DESC", limit: limit)
        : await db.query("audit_log",
            where: "action = ?", whereArgs: [action], orderBy: "id DESC", limit: limit);
    return rows.map(AuditLog.fromMap).toList();
  }

  /// برچسب فارسی عملیات‌ها
  static const Map<String, String> actionLabels = {
    "login": "ورود به سامانه",
    "logout": "خروج از سامانه",
    "article_create": "ثبت خبر",
    "article_update": "ویرایش خبر",
    "article_delete": "حذف خبر",
    "article_review": "بررسی خبر",
    "report_generate": "تولید پایش‌نامه",
    "report_delete": "حذف پایش‌نامه",
    "source_add": "افزودن منبع",
    "source_update": "ویرایش منبع",
    "source_delete": "حذف منبع",
    "region_add": "افزودن منطقه",
    "region_update": "ویرایش منطقه",
    "region_delete": "حذف منطقه",
    "category_add": "افزودن دسته‌بندی",
    "category_update": "ویرایش دسته‌بندی",
    "category_delete": "حذف دسته‌بندی",
    "user_add": "افزودن کاربر",
    "user_update": "ویرایش کاربر",
    "user_delete": "غیرفعال‌سازی کاربر",
    "backup_create": "ایجاد پشتیبان",
    "backup_restore": "بازیابی پشتیبان",
    "settings_update": "تغییر تنظیمات",
  };
}
