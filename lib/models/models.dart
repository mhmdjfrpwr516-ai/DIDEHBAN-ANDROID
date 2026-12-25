/// models/models.dart
/// مدل‌های داده - متناظر models/article.py, category.py, report.py, user.py + مناطق/حسابرسی

/// مدل خبر - متناظر Article
class Article {
  final int? id;
  String title;
  String? summary;
  String content;
  String? sourceName;
  int? sourceId;
  String? sourceUrl;
  DateTime? publishedAt;
  DateTime? registeredAt;
  int? categoryId;
  String? categoryName;
  String? geoScope;
  String? locationName;
  int? regionId;
  String? regionName;
  String? keywords;
  String? imagePath;
  String? additionalNotes;
  String? internalNotes;
  String status;
  int importance;
  bool isImportant;
  String? reviewComment;
  DateTime? reviewedAt;
  int viewCount;
  bool isActive;

  Article({
    this.id,
    required this.title,
    this.summary,
    required this.content,
    this.sourceName,
    this.sourceId,
    this.sourceUrl,
    this.publishedAt,
    this.registeredAt,
    this.categoryId,
    this.categoryName,
    this.geoScope,
    this.locationName,
    this.regionId,
    this.regionName,
    this.keywords,
    this.imagePath,
    this.additionalNotes,
    this.internalNotes,
    this.status = "draft",
    this.importance = 3,
    this.isImportant = false,
    this.reviewComment,
    this.reviewedAt,
    this.viewCount = 0,
    this.isActive = true,
  });

  List<String> get keywordsList {
    if (keywords == null || keywords!.isEmpty) return [];
    return keywords!.split(",").map((k) => k.trim()).where((k) => k.isNotEmpty).toList();
  }

  /// تصاویر چندگانه با جداکننده | (متناظر نسخه ویندوز)
  List<String> get imagesList {
    if (imagePath == null || imagePath!.isEmpty) return [];
    return imagePath!.split("|").map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  factory Article.fromMap(Map<String, Object?> m) => Article(
        id: m["id"] as int?,
        title: (m["title"] ?? "") as String,
        summary: m["summary"] as String?,
        content: (m["content"] ?? "") as String,
        sourceName: m["source_name"] as String?,
        sourceId: m["source_id"] as int?,
        sourceUrl: m["source_url"] as String?,
        publishedAt: DateTime.tryParse((m["published_at"] ?? "") as String),
        registeredAt: DateTime.tryParse((m["registered_at"] ?? "") as String),
        categoryId: m["category_id"] as int?,
        categoryName: m["category_name"] as String?,
        geoScope: m["geo_scope"] as String?,
        locationName: m["location_name"] as String?,
        regionId: m["region_id"] as int?,
        regionName: m["region_name"] as String?,
        keywords: m["keywords"] as String?,
        imagePath: m["image_path"] as String?,
        additionalNotes: m["additional_notes"] as String?,
        internalNotes: m["internal_notes"] as String?,
        status: (m["status"] ?? "draft") as String,
        importance: (m["importance"] ?? 3) as int,
        isImportant: ((m["is_important"] ?? 0) as int) == 1,
        reviewComment: m["review_comment"] as String?,
        reviewedAt: DateTime.tryParse((m["reviewed_at"] ?? "") as String),
        viewCount: (m["view_count"] ?? 0) as int,
        isActive: ((m["is_active"] ?? 1) as int) == 1,
      );
}

/// مدل دسته‌بندی - متناظر Category
class Category {
  final int? id;
  final String name;
  final String? description;
  final int sortOrder;
  final bool isActive;

  Category({
    this.id,
    required this.name,
    this.description,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m["id"] as int?,
        name: (m["name"] ?? "") as String,
        description: m["description"] as String?,
        sortOrder: (m["sort_order"] ?? 0) as int,
        isActive: ((m["is_active"] ?? 1) as int) == 1,
      );
}

/// مدل منبع خبری - متناظر Source + لوگو
class Source {
  final int? id;
  final String name;
  final String? sourceType;
  final String? url;
  final String? description;
  final int reliability; // 1 تا 5
  final String? logoPath;
  final bool isActive;

  Source({
    this.id,
    required this.name,
    this.sourceType,
    this.url,
    this.description,
    this.reliability = 3,
    this.logoPath,
    this.isActive = true,
  });

  factory Source.fromMap(Map<String, Object?> m) => Source(
        id: m["id"] as int?,
        name: (m["name"] ?? "") as String,
        sourceType: m["source_type"] as String?,
        url: m["url"] as String?,
        description: m["description"] as String?,
        reliability: (m["reliability"] ?? 3) as int,
        logoPath: m["logo_path"] as String?,
        isActive: ((m["is_active"] ?? 1) as int) == 1,
      );
}

/// مدل منطقه جغرافیایی
class Region {
  final int? id;
  final String name;
  final String? parentName;
  final bool isActive;

  Region({
    this.id,
    required this.name,
    this.parentName,
    this.isActive = true,
  });

  factory Region.fromMap(Map<String, Object?> m) => Region(
        id: m["id"] as int?,
        name: (m["name"] ?? "") as String,
        parentName: m["parent_name"] as String?,
        isActive: ((m["is_active"] ?? 1) as int) == 1,
      );
}

/// مدل پایش‌نامه - متناظر Report
class Report {
  final int? id;
  final String title;
  final String? reportNumber;
  final String reportDate; // ISO
  final String? periodStart;
  final String? periodEnd;
  final String? unitName;
  final String? description;
  final String? pdfPath;
  final String template;
  final bool includeImage;
  final bool includeToc;
  final bool includeStats;
  final DateTime? generatedAt;
  final int articlesCount;

  Report({
    this.id,
    required this.title,
    this.reportNumber,
    required this.reportDate,
    this.periodStart,
    this.periodEnd,
    this.unitName,
    this.description,
    this.pdfPath,
    this.template = "standard",
    this.includeImage = true,
    this.includeToc = true,
    this.includeStats = true,
    this.generatedAt,
    this.articlesCount = 0,
  });

  factory Report.fromMap(Map<String, Object?> m) => Report(
        id: m["id"] as int?,
        title: (m["title"] ?? "") as String,
        reportNumber: m["report_number"] as String?,
        reportDate: (m["report_date"] ?? "") as String,
        periodStart: m["period_start"] as String?,
        periodEnd: m["period_end"] as String?,
        unitName: m["unit_name"] as String?,
        description: m["description"] as String?,
        pdfPath: m["pdf_path"] as String?,
        template: (m["template"] ?? "standard") as String,
        includeImage: ((m["include_image"] ?? 1) as int) == 1,
        includeToc: ((m["include_toc"] ?? 1) as int) == 1,
        includeStats: ((m["include_stats"] ?? 1) as int) == 1,
        generatedAt: DateTime.tryParse((m["generated_at"] ?? "") as String),
        articlesCount: (m["articles_count"] ?? 0) as int,
      );
}

/// مدل کاربر - متناظر User
class User {
  final int? id;
  final String username;
  final String fullName;
  final String role;
  final bool isActive;
  final bool mustChangePassword;
  final String? position;
  final String? department;
  final String? email;
  final String? phone;

  User({
    this.id,
    required this.username,
    required this.fullName,
    this.role = "viewer",
    this.isActive = true,
    this.mustChangePassword = false,
    this.position,
    this.department,
    this.email,
    this.phone,
  });

  factory User.fromMap(Map<String, Object?> m) => User(
        id: m["id"] as int?,
        username: (m["username"] ?? "") as String,
        fullName: (m["full_name"] ?? "") as String,
        role: (m["role"] ?? "viewer") as String,
        isActive: ((m["is_active"] ?? 1) as int) == 1,
        mustChangePassword: ((m["must_change_password"] ?? 0) as int) == 1,
        position: m["position"] as String?,
        department: m["department"] as String?,
        email: m["email"] as String?,
        phone: m["phone"] as String?,
      );
}

/// مدل رکورد حسابرسی - متناظر AuditLogger
class AuditLog {
  final int? id;
  final int? userId;
  final String? username;
  final String action;
  final String? entityType;
  final int? entityId;
  final String? description;
  final String createdAt;

  AuditLog({
    this.id,
    this.userId,
    this.username,
    required this.action,
    this.entityType,
    this.entityId,
    this.description,
    required this.createdAt,
  });

  factory AuditLog.fromMap(Map<String, Object?> m) => AuditLog(
        id: m["id"] as int?,
        userId: m["user_id"] as int?,
        username: m["username"] as String?,
        action: (m["action"] ?? "") as String,
        entityType: m["entity_type"] as String?,
        entityId: m["entity_id"] as int?,
        description: m["description"] as String?,
        createdAt: (m["created_at"] ?? "") as String,
      );
}
