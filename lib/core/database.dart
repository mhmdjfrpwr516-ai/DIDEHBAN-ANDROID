/// core/database.dart
/// پایگاه‌داده SQLite - متناظر database/connection.py و models/*.py نسخه ویندوز
/// ساختار جداول همان نام ستون‌های SQLAlchemy را حفظ می‌کند.

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  DatabaseHelper._();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _init();
    return _database!;
  }

  Future<Database> _init() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, "dideban.db");
    return await openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) => db.execute("PRAGMA foreign_keys = ON"),
      onCreate: _onCreate,
    );
  }

  /// مسیر فایل دیتابیس (برای پشتیبان‌گیری)
  Future<String> dbPath() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return p.join(docsDir.path, "dideban.db");
  }

  /// مسیر پوشه خروجی گزارش‌ها (متناظر exports/)
  Future<String> exportDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, "exports"));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  /// مسیر پوشه تصاویر اخبار (متناظر data/images/)
  Future<String> imagesDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, "images"));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  Future<void> _onCreate(Database db, int version) async {
    // جدول کاربران - متناظر models/user.py
    await db.execute("""
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT,
        full_name TEXT,
        email TEXT,
        phone TEXT,
        position TEXT,
        department TEXT,
        role TEXT NOT NULL DEFAULT 'viewer',
        is_active INTEGER NOT NULL DEFAULT 1,
        must_change_password INTEGER NOT NULL DEFAULT 0,
        failed_login_attempts INTEGER NOT NULL DEFAULT 0,
        locked_until TEXT,
        last_login_at TEXT,
        is_active_flag INTEGER,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول دسته‌بندی‌ها - متناظر models/category.py
    await db.execute("""
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        color TEXT,
        sort_order INTEGER DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول منابع - متناظر models/category.py (Source)
    await db.execute("""
      CREATE TABLE sources (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        source_type TEXT,
        url TEXT,
        reliability INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول اصلی اخبار - متناظر models/article.py
    await db.execute("""
      CREATE TABLE articles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        summary TEXT,
        content TEXT NOT NULL,
        source_name TEXT,
        source_id INTEGER,
        source_url TEXT,
        published_at TEXT,
        registered_at TEXT NOT NULL,
        category_id INTEGER,
        geo_scope TEXT,
        location_name TEXT,
        keywords TEXT,
        image_path TEXT,
        additional_notes TEXT,
        status TEXT NOT NULL DEFAULT 'draft',
        importance INTEGER DEFAULT 3,
        user_id INTEGER,
        reviewer_id INTEGER,
        reviewed_at TEXT,
        review_comment TEXT,
        duplicate_of_id INTEGER,
        similarity_score REAL DEFAULT 0.0,
        view_count INTEGER DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id),
        FOREIGN KEY (source_id) REFERENCES sources(id)
      )
    """);

    // جدول پایش‌نامه‌ها - متناظر models/report.py
    await db.execute("""
      CREATE TABLE reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        report_number TEXT,
        report_date TEXT NOT NULL,
        period_start TEXT,
        period_end TEXT,
        unit_name TEXT,
        description TEXT,
        pdf_path TEXT,
        include_image INTEGER DEFAULT 1,
        include_toc INTEGER DEFAULT 1,
        include_stats INTEGER DEFAULT 1,
        user_id INTEGER,
        generated_at TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول رابط پایش‌نامه-خبر - متناظر models/report.py (ReportArticle)
    await db.execute("""
      CREATE TABLE report_articles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        report_id INTEGER NOT NULL,
        article_id INTEGER NOT NULL,
        "order" INTEGER DEFAULT 0,
        included_summary TEXT,
        included_image INTEGER DEFAULT 1,
        page_number INTEGER,
        created_at TEXT,
        FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE,
        FOREIGN KEY (article_id) REFERENCES articles(id) ON DELETE CASCADE
      )
    """);

    // جدول تنظیمات - متناظر models/system.py (AppSetting)
    await db.execute("""
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        value TEXT,
        value_type TEXT DEFAULT 'string',
        description TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // ایندکس‌ها (متناظر index=True مدل‌های SQLAlchemy)
    await db.execute("CREATE INDEX idx_articles_title ON articles(title)");
    await db.execute("CREATE INDEX idx_articles_status ON articles(status)");
    await db.execute("CREATE INDEX idx_articles_published ON articles(published_at)");
    await db.execute("CREATE INDEX idx_articles_category ON articles(category_id)");
    await db.execute("CREATE INDEX idx_reports_date ON reports(report_date)");
  }
}
