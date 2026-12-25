/// core/constants.dart
/// ثابت‌های نرم‌افزار دیده‌بان - متناظر config/constants.py نسخه ویندوز

class AppConstants {
  static const String appName = "دیده‌بان";
  static const String appTitle = "سامانه رصد و پایش و اثرسنجی شهرستان خوی";
  static const String appShortTitle = "سامانه پایش اخبار و رویدادها";
  static const String appVersion = "1.0.0-android";
  static const String appOrganization = "واحد پایش اخبار";
  static const String dbName = "dideban.db";

  // ورود پیش‌فرض (متناظر database/seed.py نسخه ویندوز)
  static const String defaultUsername = "admin";
  static const String defaultPassword = "Admin@123";
  static const String defaultFullName = "مدیر سامانه";
}

/// رنگ‌بندی سازمانی - متناظر COLORS
class AppColors {
  static const int primary = 0xFF142D4E; // سرمه‌ای
  static const int secondary = 0xFF286F82; // فیروزه‌ای
  static const int accent = 0xFFF68A32; // نارنجی
  static const int danger = 0xFFC83D48; // قرمز
  static const int white = 0xFFFFFFFF;
  static const int lightGray = 0xFFF1F4F7;
  static const int darkGray = 0xFF3A4A5C;
  static const int mediumGray = 0xFF8A99A8;
  static const int success = 0xFF2E8B57;
  static const int warning = 0xFFF0AD4E;
  static const int info = 0xFF31708F;
  static const int border = 0xFFD5DCE3;
  static const int rowAlt = 0xFFF8FAFC;
}

/// وضعیت‌های خبر - متناظر ARTICLE_STATUS
const Map<String, String> articleStatus = {
  "draft": "پیش‌نویس",
  "pending": "در انتظار بررسی",
  "approved": "تأییدشده",
  "rejected": "ردشده",
};

/// رنگ پس‌زمینه وضعیت‌ها (متناظر color_map در رابط ویندوز)
const Map<String, int> statusColors = {
  "draft": AppColors.mediumGray,
  "pending": AppColors.accent,
  "approved": AppColors.success,
  "rejected": AppColors.danger,
};

/// محدوده‌های جغرافیایی - متناظر GEO_SCOPES
const Map<String, String> geoScopes = {
  "local": "محلی / شهرستان",
  "provincial": "استانی",
  "national": "کشوری",
  "regional": "منطقه‌ای",
  "international": "بین‌المللی",
};

/// دسته‌بندی‌های اولیه - متناظر DEFAULT_CATEGORIES
const List<String> defaultCategories = [
  "اخبار شهرستان",
  "اخبار استان",
  "اخبار کشور",
  "اخبار اجتماعی",
  "اخبار اقتصادی",
  "اخبار فرهنگی",
  "اخبار سیاسی",
  "اخبار آموزشی",
  "اخبار عمرانی",
  "اخبار حوادث",
  "اخبار سایر حوزه‌ها",
];

/// محدودیت‌های ورودی - متناظر MAX_*_LENGTH
class InputLimits {
  static const int maxTitleLength = 500;
  static const int maxSummaryLength = 2000;
  static const int maxContentLength = 50000;
  static const int maxKeywordLength = 200;
  static const int maxImageSizeMB = 5;
}
