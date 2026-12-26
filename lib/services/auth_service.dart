/// services/auth_service.dart
/// سرویس احراز هویت - متناظر services/auth_service.py + database/seed.py
/// هش گذرواژه با SHA-256 + نمک (سازگار با معماری ویندوزی از نظر منطق)

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class AuthService {
  Future<Database> get _db => DatabaseHelper.instance.database;

  String _hash(String password, String salt) {
    return sha256.convert(utf8.encode("$salt:$password")).toString();
  }

  /// ورود کاربر - متناظر authenticate
  Future<User?> authenticate(String username, String password) async {
    final db = await _db;
    final rows = await db.query("users",
        where: "username = ?", whereArgs: [username.trim()]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    if (((row["is_active"] ?? 1) as int) != 1) return null;

    final storedHash = row["password_hash"] as String?;
    final salt = (row["password_salt"] ?? "") as String;
    if (storedHash == null) return null;

    final until = parseDbDate(row["locked_until"] as String?);
    if (until != null && until.isAfter(DateTime.now())) {
      throw Exception("به‌دلیل تلاش‌های ناموفق، چند دقیقه دیگر دوباره امتحان کنید.");
    }
    final ok = _hash(password, salt) == storedHash;
    final fails =
        ok ? 0 : ((row["failed_login_attempts"] ?? 0) as int) + 1;
    await db.update(
      "users",
      {
        "failed_login_attempts": fails >= 5 ? 0 : fails,
        "locked_until": fails >= 5
            ? dbDateTime(DateTime.now().add(const Duration(minutes: 5)))
            : null,
      },
      where: "id = ?",
      whereArgs: [row["id"]],
    );
    if (!ok) return null;

    // به‌روزرسانی آخرین ورود
    await db.update(
      "users",
      {"last_login_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [row["id"]],
    );
    return User.fromMap(row);
  }

  /// دریافت کاربر بر اساس نام کاربری (برای بازسازی نشست آفلاین)
  Future<User?> getUserByUsername(String username) async {
    final db = await _db;
    final rows = await db
        .query("users", where: "username = ?", whereArgs: [username.trim()]);
    if (rows.isEmpty) return null;
    if (((rows.first["is_active"] ?? 1) as int) != 1) return null;
    return User.fromMap(rows.first);
  }

  /// تغییر گذرواژه
  Future<void> changePassword(int userId, String newPassword) async {
    final db = await _db;
    final salt = _hash(userId.toString(), DateTime.now().toString()).substring(0, 16);
    await db.update(
      "users",
      {
        "password_hash": _hash(newPassword, salt),
        "password_salt": salt,
        "must_change_password": 0,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [userId],
    );
  }

  /// ایجاد داده‌های اولیه - متناظر seed_initial_data
  /// کاربر مدیر پیش‌فرض + دسته‌بندی‌های پیش‌فرض + منابع نمونه
  Future<void> seedIfNeeded() async {
    final db = await _db;

    // ۱. کاربر مدیر پیش‌فرض: admin / Admin@123
    final admins = await db.query("users", where: "role = 'admin'");
    if (admins.isEmpty) {
      final salt = "dideban_default_salt";
      await db.insert("users", {
        "username": AppConstants.defaultUsername,
        "password_hash": _hash(AppConstants.defaultPassword, salt),
        "password_salt": salt,
        "full_name": AppConstants.defaultFullName,
        "email": "admin@dideban.local",
        "position": "مدیر سامانه",
        "department": "واحد فناوری اطلاعات",
        "role": "admin",
        "is_active": 1,
        "must_change_password": 1,
        "failed_login_attempts": 0,
        "created_at": dbDateTime(DateTime.now()),
        "updated_at": dbDateTime(DateTime.now()),
      });
    }

    // ۲. دسته‌بندی‌های پیش‌فرض (متناظر DEFAULT_CATEGORIES)
    final cats = await db.query("categories");
    if (cats.isEmpty) {
      for (int i = 0; i < defaultCategories.length; i++) {
        await db.insert("categories", {
          "name": defaultCategories[i],
          "description": "دسته‌بندی ${defaultCategories[i]}",
          "sort_order": i,
          "is_active": 1,
          "created_at": dbDateTime(DateTime.now()),
          "updated_at": dbDateTime(DateTime.now()),
        });
      }
    }

    // ۳. تنظیمات پیش‌فرض - متناظر get_settings_dict
    final settings = await db.query("app_settings");
    if (settings.isEmpty) {
      const defaults = {
        "unit_name": "واحد پایش اخبار شهرستان خوی",
        "organization_name": "سازمان",
        "report_title": "پایش‌نامه خبری",
        "report_header_text": "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
        "report_footer_text": "نرم‌افزار دیده‌بان",
      };
      for (final e in defaults.entries) {
        await db.insert("app_settings", {
          "key": e.key,
          "value": e.value,
          "value_type": "string",
          "created_at": dbDateTime(DateTime.now()),
          "updated_at": dbDateTime(DateTime.now()),
        });
      }
    }
  }

  /// خواندن تنظیمات - متناظر SettingsRepository
  Future<Map<String, String>> getSettings() async {
    final db = await _db;
    final rows = await db.query("app_settings");
    final out = <String, String>{};
    for (final r in rows) {
      out[r["key"] as String] = (r["value"] ?? "") as String;
    }
    return out;
  }

  /// ذخیره تنظیمات - متناظر SettingsRepository.update
  Future<void> saveSettings(Map<String, String> values) async {
    final db = await _db;
    final now = dbDateTime(DateTime.now());
    for (final e in values.entries) {
      final exists = await db.query("app_settings",
          where: "key = ?", whereArgs: [e.key]);
      if (exists.isEmpty) {
        await db.insert("app_settings", {
          "key": e.key,
          "value": e.value,
          "value_type": "string",
          "created_at": now,
          "updated_at": now,
        });
      } else {
        await db.update("app_settings", {"value": e.value, "updated_at": now},
            where: "key = ?", whereArgs: [e.key]);
      }
    }
  }
}
