/// models/models.dart
/// مدل‌های داده - متناظر models/article.py, category.py, report.py, user.py

/// مدل خبر - متناظر Article
class Article {
  final int? id;
  String title;
  String? summary;
  String content;
  String? sourceName;
  String? sourceUrl;
  DateTime? publishedAt;
  DateTime? registeredAt;
  int? categoryId;
  String? categoryName;
  String? geoScope;
  String? locationName;
  String? keywords;
  String? imagePath;
  String? additionalNotes;
  String status;
  int importance;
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
    this.sourceUrl,
    this.publishedAt,
    this.registeredAt,
    this.categoryId,
    this.categoryName,
    this.geoScope,
    this.locationName,
    this.keywords,
    this.imagePath,
    this.additionalNotes,
    this.status = "draft",
    this.importance = 3,
    this.reviewComment,
    this.reviewedAt,
    this.viewCount = 0,
    this.isActive = true,
  });

  List<String> get keywordsList {
    if (keywords == null || keywords!.isEmpty) return [];
    return keywords!.split(",").map((k) => k.trim()).where((k) => k.isNotEmpty).toList();
  }

  factory Article.fromMap(Map<String, Object?> m) => Article(
        id: m["id"] as int?,
        title: (m["title"] ?? "") as String,
        summary: m["summary"] as String?,
        content: (m["content"] ?? "") as String,
        sourceName: m["source_name"] as String?,
        sourceUrl: m["source_url"] as String?,
        publishedAt: DateTime.tryParse((m["published_at"] ?? "") as String),
        registeredAt: DateTime.tryParse((m["registered_at"] ?? "") as String),
        categoryId: m["category_id"] as int?,
        categoryName: m["category_name"] as String?,
        geoScope: m["geo_scope"] as String?,
        locationName: m["location_name"] as String?,
        keywords: m["keywords"] as String?,
        imagePath: m["image_path"] as String?,
        additionalNotes: m["additional_notes"] as String?,
        status: (m["status"] ?? "draft") as String,
        importance: (m["importance"] ?? 3) as int,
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

  User({
    this.id,
    required this.username,
    required this.fullName,
    this.role = "viewer",
    this.isActive = true,
    this.mustChangePassword = false,
    this.position,
    this.department,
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
      );
}
