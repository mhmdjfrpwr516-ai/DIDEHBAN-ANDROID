/// core/constants.dart
/// ثابت‌های نرم‌افزار دیده‌بان - متناظر config/constants.py نسخه ویندوز

class AppConstants {
  static const String appName = "دیده‌بان";
  static const String appTitle = "سامانه رصد و پایش و اثرسنجی شهرستان خوی";
  static const String appShortTitle = "سامانه پایش اخبار و رویدادها";
  static const String appVersion = "2.0.0";
  static const String appVersionFa = "دیده‌بان نسخه ۲.۰.۰";
  static const String appOrganization = "واحد پایش اخبار";
  static const String dbName = "dideban.db";

  // سازنده نرم‌افزار
  static const String developerName = "محمد جعفرپور";
  static const String developerTitle = "طراحی و توسعه نرم‌افزار";

  // ورود پیش‌فرض (متناظر database/seed.py نسخه ویندوز)
  static const String defaultUsername = "admin";
  static const String defaultPassword = "Admin@123";
  static const String defaultFullName = "مدیر سامانه";
}

/// رنگ‌بندی سازمانی - متناظر COLORS نسخه ویندوز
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
  static const int hover = 0xFFE8EDF2;
  // رنگ‌های پرچم ایران
  static const int flagGreen = 0xFF2E8B57;
  static const int flagRed = 0xFFC83D48;
  // پس‌زمینه‌های خاص PDF (متناظر HexColor نسخه ویندوز)
  static const int creamBox = 0xFFFFF8F0;
  static const int metaBoxBg = 0xFFF8FAFC;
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

/// نقش‌های کاربری - متناظر USER_ROLES
const Map<String, String> userRoles = {
  "admin": "مدیر سامانه",
  "monitor": "مسئول پایش",
  "reviewer": "کارشناس بررسی",
  "reporter": "تهیه‌کننده گزارش",
  "viewer": "مشاهده‌گر",
};

/// نوع منابع خبری (شامل پیام‌رسان‌های داخلی)
const Map<String, String> sourceTypes = {
  "website": "وب‌سایت خبری",
  "agency": "خبرگزاری",
  "newspaper": "روزنامه",
  "telegram": "Telegram",
  "eitaa": "Eitaa",
  "rubika": "Rubika",
  "other": "سایر",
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

/// لوگوهای سازمانی همراه برنامه (برای جلد پایش‌نامه و انتخاب در تنظیمات)
const List<String> bundledOrgLogos = [
  "logo_pasdaran.png",
  "logo_basij.png",
  "logo_org1.png",
  "logo_org2.png",
];

const Map<String, String> bundledOrgLogoNames = {
  "logo_pasdaran.png": "پیش‌فرض سمت راست جلد",
  "logo_basij.png": "پیش‌فرض سمت چپ جلد",
  "logo_org1.png": "لوگوی سازمانی ۱",
  "logo_org2.png": "لوگوی سازمانی ۲",
};

/// قالب‌های پایش‌نامه
const Map<String, String> reportTemplates = {
  "standard": "استاندارد (خلاصه + متن کامل + توضیحات)",
  "summary": "خلاصه (فقط خلاصه اخبار)",
  "detailed": "تفصیلی (متن کامل + یادداشت کارشناس)",
};

/// تنظیمات پیش‌فرض پایش‌نامه - متناظر get_settings_dict نسخه ویندوز
const Map<String, String> defaultSettings = {
  "unit_name": "واحد پایش اخبار شهرستان خوی",
  "organization_name": "سازمان",
  "report_title": "پایش‌نامه خبری",
  "report_header_text": "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
  "report_footer_text": "نرم‌افزار دیده‌بان",
  "include_iranian_flag": "1",
  "logo_left": "",
  "logo_right": "",
  "app_logo_pdf": "",
};

/// محدودیت‌های ورودی - متناظر MAX_*_LENGTH
class InputLimits {
  static const int maxTitleLength = 500;
  static const int maxSummaryLength = 2000;
  static const int maxContentLength = 50000;
  static const int maxKeywordLength = 200;
  static const int maxImageSizeMB = 5;
}

/// کلمات توقف برای تحلیل کلیدواژه‌ها - متناظر STOP_WORDS (گزیده)
const Set<String> stopWords = {
  "و", "در", "به", "از", "که", "این", "را", "با", "است", "برای", "آن",
  "یک", "تا", "بر", "یا", "هم", "نیز", "اما", "اگر", "هر", "ما", "شما",
  "او", "آنها", "ای", "ها", "های", "شد", "شده", "می", "بود", "هست",
  "باشد", "شود", "کند", "کرد", "کنند", "بودن", "هستند", "نه", "بلکه",
  "چه", "کی", "کجا", "چرا", "چون", "پس", "بی", "جز", "چند", "همه",
  "هیچ", "خود", "وقتی", "هنگام", "بعد", "قبل", "زیرا", "گاه", "ولی",
  "بنابراین", "همچنین", "the", "a", "an", "and", "or", "in", "on", "at",
  "to", "for", "of", "with", "by", "is", "are", "was", "were", "be",
};
