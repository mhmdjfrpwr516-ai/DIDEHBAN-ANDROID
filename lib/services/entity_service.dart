/// services/entity_service.dart
/// سرویس مدیریت موجودیت‌ها: منابع خبری، مناطق، کاربران
/// متناظر SourceService + CategoryService + UserService نسخه ویندوز

import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class EntityService {
  Future<Database> get _db => DatabaseHelper.instance.database;

  String _hash(String password, String salt) {
    return sha256.convert(utf8.encode("$salt:$password")).toString();
  }

  // ------------------------- منابع خبری -------------------------

  Future<List<Source>> getSources({bool onlyActive = true}) async {
    final db = await _db;
    final rows = await db.query("sources",
        where: onlyActive ? "is_active=1" : null,
        orderBy: "name ASC");
    return rows.map(Source.fromMap).toList();
  }

  Future<Source?> getSourceById(int id) async {
    final db = await _db;
    final rows = await db.query("sources", where: "id = ?", whereArgs: [id]);
    return rows.isEmpty ? null : Source.fromMap(rows.first);
  }

  Future<int> addSource(Source s) async {
    final db = await _db;
    if (s.name.trim().isEmpty) throw Exception("نام منبع الزامی است.");
    final dup = await db.query("sources", where: "name = ?", whereArgs: [s.name.trim()]);
    if (dup.isNotEmpty) throw Exception("منبعی با این نام از قبل ثبت شده است.");
    return await db.insert("sources", {
      "name": s.name.trim(),
      "source_type": s.sourceType,
      "url": s.url,
      "description": s.description,
      "reliability": s.reliability,
      "logo_path": s.logoPath,
      "is_active": 1,
      "created_at": dbDateTime(DateTime.now()),
      "updated_at": dbDateTime(DateTime.now()),
    });
  }

  Future<void> updateSource(Source s) async {
    final db = await _db;
    if (s.id == null) throw Exception("شناسه منبع نامعتبر است.");
    if (s.name.trim().isEmpty) throw Exception("نام منبع الزامی است.");
    final dup = await db
        .query("sources", where: "name = ? AND id != ?", whereArgs: [s.name.trim(), s.id]);
    if (dup.isNotEmpty) throw Exception("منبعی با این نام از قبل ثبت شده است.");
    await db.update(
      "sources",
      {
        "name": s.name.trim(),
        "source_type": s.sourceType,
        "url": s.url,
        "description": s.description,
        "reliability": s.reliability,
        "logo_path": s.logoPath,
        "is_active": s.isActive ? 1 : 0,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [s.id],
    );
  }

  Future<void> deleteSource(int id) async {
    final db = await _db;
    // ارتباط اخبار با منبع فقط از طریق source_id - حذف منطقی منبع
    final used = await db.query("articles",
        where: "source_id = ? AND is_active=1", whereArgs: [id]);
    if (used.isNotEmpty) {
      // غیرفعال‌سازی به‌جای حذف فیزیکی
      await db.update("sources", {"is_active": 0, "updated_at": dbDateTime(DateTime.now())},
          where: "id = ?", whereArgs: [id]);
      throw Exception("این منبع در اخبار فعال استفاده شده؛ به‌صورت غیرفعال ثبت شد.");
    }
    await db.delete("sources", where: "id = ?", whereArgs: [id]);
  }

  /// شمارش اخبار هر منبع
  Future<Map<int, int>> sourceUsageCounts() async {
    final db = await _db;
    final rows = await db.rawQuery("""
      SELECT source_id, COUNT(*) c FROM articles
      WHERE is_active=1 AND source_id IS NOT NULL GROUP BY source_id
    """);
    return {for (final r in rows) r["source_id"] as int: (r["c"] as int?) ?? 0};
  }

  /// همگام‌سازی source_name اخبار با نام منبع مرجع
  Future<void> syncArticleSourceNames(int sourceId, String name) async {
    final db = await _db;
    await db.update("articles", {"source_name": name},
        where: "source_id = ?", whereArgs: [sourceId]);
  }

  // ------------------------- مناطق -------------------------

  Future<List<Region>> getRegions({bool onlyActive = true}) async {
    final db = await _db;
    final rows = await db.query("regions",
        where: onlyActive ? "is_active=1" : null,
        orderBy: "id ASC");
    return rows.map(Region.fromMap).toList();
  }

  Future<int> addRegion(String name, {String? parentName}) async {
    final db = await _db;
    if (name.trim().isEmpty) throw Exception("نام منطقه الزامی است.");
    final dup = await db.query("regions", where: "name = ?", whereArgs: [name.trim()]);
    if (dup.isNotEmpty) throw Exception("منطقه‌ای با این نام وجود دارد.");
    return await db.insert("regions", {
      "name": name.trim(),
      "parent_name": parentName,
      "is_active": 1,
      "created_at": dbDateTime(DateTime.now()),
      "updated_at": dbDateTime(DateTime.now()),
    });
  }

  Future<void> updateRegion(int id, String name, {String? parentName}) async {
    final db = await _db;
    if (name.trim().isEmpty) throw Exception("نام منطقه الزامی است.");
    final dup = await db
        .query("regions", where: "name = ? AND id != ?", whereArgs: [name.trim(), id]);
    if (dup.isNotEmpty) throw Exception("منطقه‌ای با این نام وجود دارد.");
    await db.update(
      "regions",
      {"name": name.trim(), "parent_name": parentName, "updated_at": dbDateTime(DateTime.now())},
      where: "id = ?",
      whereArgs: [id],
    );
  }

  Future<void> deleteRegion(int id) async {
    final db = await _db;
    final used = await db.query("articles",
        where: "region_id = ? AND is_active=1", whereArgs: [id]);
    if (used.isNotEmpty) {
      throw Exception("این منطقه در ${used.length} خبر استفاده شده و قابل حذف نیست.");
    }
    await db.delete("regions", where: "id = ?", whereArgs: [id]);
  }

  // ------------------------- کاربران -------------------------

  Future<List<User>> getUsers() async {
    final db = await _db;
    final rows = await db.query("users", orderBy: "id ASC");
    return rows.map(User.fromMap).toList();
  }

  Future<int> addUser(User u, String password) async {
    final db = await _db;
    if (u.username.trim().isEmpty) throw Exception("نام کاربری الزامی است.");
    if (password.length < 6) throw Exception("گذرواژه باید حداقل ۶ کاراکتر باشد.");
    final dup = await db
        .query("users", where: "username = ?", whereArgs: [u.username.trim()]);
    if (dup.isNotEmpty) throw Exception("نام کاربری تکراری است.");
    final salt =
        _hash(u.username.trim(), DateTime.now().toString()).substring(0, 16);
    return await db.insert("users", {
      "username": u.username.trim(),
      "password_hash": _hash(password, salt),
      "password_salt": salt,
      "full_name": u.fullName,
      "email": u.email,
      "phone": u.phone,
      "position": u.position,
      "department": u.department,
      "role": u.role,
      "is_active": u.isActive ? 1 : 0,
      "must_change_password": 1,
      "failed_login_attempts": 0,
      "created_at": dbDateTime(DateTime.now()),
      "updated_at": dbDateTime(DateTime.now()),
    });
  }

  Future<void> updateUser(User u) async {
    final db = await _db;
    if (u.id == null) throw Exception("شناسه کاربر نامعتبر است.");
    if (u.role != "admin" || !u.isActive) {
      final others = await db.query("users",
          where: "role='admin' AND is_active=1 AND id != ?", whereArgs: [u.id]);
      if (others.isEmpty) {
        throw Exception("حداقل یک مدیر فعال باید باقی بماند.");
      }
    }
    await db.update(
      "users",
      {
        "full_name": u.fullName,
        "email": u.email,
        "phone": u.phone,
        "position": u.position,
        "department": u.department,
        "role": u.role,
        "is_active": u.isActive ? 1 : 0,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [u.id],
    );
  }

  /// بازنشانی گذرواژه توسط مدیر
  Future<void> resetPassword(int userId, String newPassword) async {
    final db = await _db;
    if (newPassword.length < 6) throw Exception("گذرواژه باید حداقل ۶ کاراکتر باشد.");
    final salt =
        _hash(userId.toString(), DateTime.now().toString()).substring(0, 16);
    await db.update(
      "users",
      {
        "password_hash": _hash(newPassword, salt),
        "password_salt": salt,
        "must_change_password": 0,
        "failed_login_attempts": 0,
        "updated_at": dbDateTime(DateTime.now()),
      },
      where: "id = ?",
      whereArgs: [userId],
    );
  }

  Future<void> deleteUser(int id, {required int currentUserId}) async {
    if (id == currentUserId) throw Exception("حذف کاربر جاری مجاز نیست.");
    final db = await _db;
    final admins = await db.query("users", where: "role='admin' AND is_active=1 AND id != ?",
        whereArgs: [id]);
    final target = await db.query("users", where: "id = ?", whereArgs: [id]);
    if (target.isNotEmpty && target.first["role"] == "admin" && admins.isEmpty) {
      throw Exception("حداقل یک مدیر فعال باید باقی بماند.");
    }
    await db.update("users", {"is_active": 0, "updated_at": dbDateTime(DateTime.now())},
        where: "id = ?", whereArgs: [id]);
  }
}
