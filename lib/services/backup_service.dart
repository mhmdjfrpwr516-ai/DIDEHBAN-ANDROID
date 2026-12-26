/// services/backup_service.dart
/// سرویس پشتیبان‌گیری و بازیابی - متناظر services/backup_view.py نسخه ویندوز
/// ساخت فایل ZIP شامل پایگاه‌داده + تصاویر اخبار + لوگوهای منابع و بازیابی کامل آن

import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:share_plus/share_plus.dart';
import '../core/database.dart';

class BackupService {
  /// ساخت پشتیبان جدید - خروجی: مسیر فایل ZIP
  Future<String> createBackup() async {
    final dbHelper = DatabaseHelper.instance;
    final backupDirPath = await dbHelper.backupDir();
    final imagesDirPath = await dbHelper.imagesDir();
    final logosDirPath = await dbHelper.logosDir();

    // بستن اتصال دیتابیس برای کپی سالم فایل
    await dbHelper.close();
    final dbFile = File(await dbHelper.dbPath());
    if (!await dbFile.exists()) {
      throw Exception("فایل پایگاه‌داده یافت نشد.");
    }

    final ts = DateTime.now();
    final name =
        "dideban_backup_${ts.year}${_p2(ts.month)}${_p2(ts.day)}_${_p2(ts.hour)}${_p2(ts.minute)}${_p2(ts.second)}.zip";
    final zipPath = "$backupDirPath/$name";

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    await encoder.addFile(dbFile, "dideban.db");
    // تصاویر اخبار
    final imagesDir = Directory(imagesDirPath);
    if (await imagesDir.exists()) {
      await for (final f in imagesDir.list()) {
        if (f is File) await encoder.addFile(f, "images/${f.path.split('/').last}");
      }
    }
    // لوگوهای منابع
    final logosDir = Directory(logosDirPath);
    if (await logosDir.exists()) {
      await for (final f in logosDir.list()) {
        if (f is File) await encoder.addFile(f, "logos/${f.path.split('/').last}");
      }
    }
    await encoder.close();

    // اتصال دوباره دیتابیس
    await dbHelper.database;
    return zipPath;
  }

  /// بازیابی از فایل پشتیبان - با اعتبارسنجی محتوا
  Future<void> restoreBackup(String zipPath) async {
    final f = File(zipPath);
    if (!await f.exists()) throw Exception("فایل پشتیبان یافت نشد.");
    if (f.lengthSync() == 0) throw Exception("فایل پشتیبان خالی است.");

    final bytes = await f.readAsBytes();
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw Exception("فایل انتخاب‌شده یک پشتیبان معتبر دیده‌بان نیست.");
    }

    final dbEntry = archive.findFile("dideban.db");
    if (dbEntry == null) {
      throw Exception("در فایل پشتیبان، پایگاه‌داده یافت نشد.");
    }

    final dbHelper = DatabaseHelper.instance;
    final imagesDirPath = await dbHelper.imagesDir();
    final logosDirPath = await dbHelper.logosDir();

    // بستن دیتابیس، جایگزینی فایل، استخراج تصاویر
    await dbHelper.close();
    final dbPath = await dbHelper.dbPath();
    final content = dbEntry.content as List<int>;
    if (content.length < 100 ||
        String.fromCharCodes(content.take(15)) != "SQLite format 3") {
      await dbHelper.database;
      throw Exception("پایگاه‌داده داخل فایل پشتیبان معتبر نیست.");
    }
    final current = File(dbPath);
    final safety = File("$dbPath.before_restore");
    if (await current.exists()) await current.copy(safety.path);
    for (final suffix in ["-wal", "-shm", "-journal"]) {
      final side = File("$dbPath$suffix");
      if (await side.exists()) await side.delete();
    }
    await current.writeAsBytes(content, flush: true);
    try {
      final test = await dbHelper.database;
      final res = await test.rawQuery("PRAGMA integrity_check");
      if (res.isEmpty || res.first.values.first.toString() != "ok") {
        throw Exception("corrupt");
      }
    } catch (_) {
      await dbHelper.close();
      if (await safety.exists()) await safety.copy(dbPath);
      await dbHelper.database;
      throw Exception("فایل پشتیبان خراب است؛ اطلاعات قبلی حفظ شد.");
    }

    for (final entry in archive) {
      if (entry.isFile && entry.name.startsWith("images/")) {
        final name = entry.name.split("/").last;
        if (name.isNotEmpty) {
          await File("$imagesDirPath/$name").writeAsBytes(entry.content as List<int>);
        }
      } else if (entry.isFile && entry.name.startsWith("logos/")) {
        final name = entry.name.split("/").last;
        if (name.isNotEmpty) {
          await File("$logosDirPath/$name").writeAsBytes(entry.content as List<int>);
        }
      }
    }

    // اتصال دوباره و بررسی سلامت
    final db = await dbHelper.database;
    final check = await db.rawQuery("PRAGMA integrity_check");
    final status = (check.firstOrNull?["integrity_check"] ?? "ok").toString();
    if (status != "ok") {
      throw Exception("پس از بازیابی، پایگاه‌داده سالم تشخیص داده نشد: $status");
    }
  }

  /// فهرست پشتیبان‌های موجود
  Future<List<FileSystemEntity>> listBackups() async {
    final dirPath = await DatabaseHelper.instance.backupDir();
    final dir = Directory(dirPath);
    if (!await dir.exists()) return [];
    final items = await dir.list().toList();
    items.removeWhere((e) => !e.path.endsWith(".zip"));
    items.sort((a, b) => b.path.compareTo(a.path));
    return items;
  }

  Future<void> deleteBackup(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  /// اشتراک‌گذاری فایل پشتیبان (انتقال به حافظه خارجی/دریافت)
  Future<void> shareBackup(String path) async {
    await Share.shareXFiles([XFile(path)],
        text: "پشتیبان‌گیری نرم‌افزار دیده‌بان");
  }

  String _p2(int n) => n.toString().padLeft(2, "0");
}
