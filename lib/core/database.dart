/// core/database.dart
/// پایگاه‌داده SQLite - متناظر database/connection.py و models/*.py نسخه ویندوز
/// نسخه ۲: افزودن جدول مناطق، حسابرسی، ستون‌های جدید و مسیرهای پشتیبان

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

  /// بستن اتصال (برای بازیابی پشتیبان)
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// مسیر فایل دیتابیس فعلی (پس از بستن اتصال)
  Future<String> dbPath() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return p.join(docsDir.path, "dideban.db");
  }

  /// مسیر پوشه اسناد برنامه
  Future<String> documentsDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return docsDir.path;
  }

  Future<Database> _init() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, "dideban.db");
    return await openDatabase(
      dbPath,
      version: 2,
      onConfigure: (db) => db.execute("PRAGMA foreign_keys = ON"),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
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

  /// مسیر پوشه لوگوهای منابع (متناظر user_settings/logos)
  Future<String> logosDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, "logos"));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  /// مسیر پوشه پشتیبان‌ها (متناظر backups/)
  Future<String> backupDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, "backups"));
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

    // جدول منابع خبری - متناظر models/category.py (Source) + لوگو
    await db.execute("""
      CREATE TABLE sources (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        source_type TEXT,
        url TEXT,
        description TEXT,
        reliability INTEGER DEFAULT 3,
        logo_path TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول مناطق - مدیریت مناطق جغرافیایی
    await db.execute("""
      CREATE TABLE regions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        parent_name TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    """);

    // جدول اصلی اخبار - متناظر models/article.py + علامت مهم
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
        region_id INTEGER,
        keywords TEXT,
        image_path TEXT,
        additional_notes TEXT,
        internal_notes TEXT,
        status TEXT NOT NULL DEFAULT 'draft',
        importance INTEGER DEFAULT 3,
        is_important INTEGER NOT NULL DEFAULT 0,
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
        FOREIGN KEY (source_id) REFERENCES sources(id),
        FOREIGN KEY (region_id) REFERENCES regions(id)
      )
    """);

    // جدول پایش‌نامه‌ها - متناظر models/report.py + قالب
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
        template TEXT DEFAULT 'standard',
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

    // جدول حسابرسی - متناظر core/audit.py + ui/audit
    await db.execute("""
      CREATE TABLE audit_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        username TEXT,
        action TEXT NOT NULL,
        entity_type TEXT,
        entity_id INTEGER,
        description TEXT,
        created_at TEXT NOT NULL
      )
    """);

    await _createIndexes(db);
    await _seedBaseData(db);
  }

  /// مهاجرت نسخه ۱ به ۲: جدول‌ها و ستون‌های جدید
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // جدول مناطق
      final regions = await db.query("sqlite_master", where: "name = 'regions'");
      if (regions.isEmpty) {
        await db.execute("""
          CREATE TABLE regions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            parent_name TEXT,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT,
            updated_at TEXT
          )
        """);
      }

      // جدول حسابرسی
      final audit = await db.query("sqlite_master", where: "name = 'audit_log'");
      if (audit.isEmpty) {
        await db.execute("""
          CREATE TABLE audit_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            username TEXT,
            action TEXT NOT NULL,
            entity_type TEXT,
            entity_id INTEGER,
            description TEXT,
            created_at TEXT NOT NULL
          )
        """);
      }

      // ستون‌های جدید articles
      await _addColumn(db, "articles", "region_id", "INTEGER");
      await _addColumn(db, "articles", "internal_notes", "TEXT");
      await _addColumn(db, "articles", "is_important", "INTEGER NOT NULL DEFAULT 0");

      // ستون‌های جدید sources
      await _addColumn(db, "sources", "logo_path", "TEXT");
      await _addColumn(db, "sources", "description", "TEXT");

      // ستون قالب گزارش
      await _addColumn(db, "reports", "template", "TEXT DEFAULT 'standard'");

      await _createIndexes(db);
      await _seedBaseData(db);
    }
  }

  Future<void> _addColumn(Database db, String table, String col, String type) async {
    final cols = await db.rawQuery("PRAGMA table_info($table)");
    final exists = cols.any((c) => c["name"] == col);
    if (!exists) {
      await db.execute("ALTER TABLE $table ADD COLUMN $col $type");
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute("CREATE INDEX IF NOT EXISTS idx_articles_title ON articles(title)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_articles_status ON articles(status)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_articles_published ON articles(published_at)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_articles_category ON articles(category_id)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_articles_region ON articles(region_id)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_reports_date ON reports(report_date)");
    await db.execute("CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_log(created_at)");
  }

  /// داده‌های پایه مناطق - مدیریت مناطق مأموریت
  Future<void> _seedBaseData(Database db) async {
    final regions = await db.query("regions");
    if (regions.isEmpty) {
      const defaults = [
        ["خوی", "شهرستان‌های آذربایجان غربی"],
        ["شوط", "شهرستان‌های آذربایجان غربی"],
        ["چایپاره", "شهرستان‌های آذربایجان غربی"],
        ["قره‌ضیاءالدین", "شهرستان‌های آذربایجان غربی"],
        ["قطور", "شهرستان‌های آذربایجان غربی"],
        ["ارومیه", "شهرستان‌های آذربایجان غربی"],
        ["سلماس", "شهرستان‌های آذربایجان غربی"],
        ["میاندوآب", "شهرستان‌های آذربایجان غربی"],
        ["نقده", "شهرستان‌های آذربایجان غربی"],
        ["مهاباد", "شهرستان‌های آذربایجان غربی"],
        ["بوکان", "شهرستان‌های آذربایجان غربی"],
        ["پیرانشهر", "شهرستان‌های آذربایجان غربی"],
        ["اشنویه", "شهرستان‌های آذربایجان غربی"],
        ["تکاب", "شهرستان‌های آذربایجان غربی"],
        ["شهرستان‌های آذربایجان غربی", "مناطق کشور"],
        ["تبریز", "سایر مناطق کشور"],
        ["تهران", "سایر مناطق کشور"],
        ["سایر مناطق کشور", null],
      ];
      for (final r in defaults) {
        await db.insert("regions", {
          "name": r[0],
          "parent_name": r[1],
          "is_active": 1,
          "created_at": DateTime.now().toIso8601String(),
          "updated_at": DateTime.now().toIso8601String(),
        });
      }
    }
  }
}
