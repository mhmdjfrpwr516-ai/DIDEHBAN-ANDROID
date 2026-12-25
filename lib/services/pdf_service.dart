/// services/pdf_service.dart
/// مولد پایش‌نامه خبری PDF - بازسازی کامل طراحی نسخه ویندوز (reports/pdf_generator.py)
///
/// ویژگی‌های این نسخه (مطابق ویندوز):
/// - جلد رسمی: نوار سرمه‌ای + لوگوی دیده‌بان + عنوان + نوار پرچم سه‌رنگ ایران
///   + لوگوهای سازمانی (راست/چپ) + کادر «مشخصات گزارش» + نوار پایانی
/// - سربرگ و پابرگ یکپارچه در تمام صفحات داخلی + شماره گزارش در پابرگ
/// - شماره‌گذاری واقعی صفحات فهرست با «ساخت دو-پاس» (پروب صفحه‌ای A/B)
/// - «صفحه X از Y» در پابرگ همه صفحات داخلی
/// - صفحات خبر: نوار سرمه‌ای عنوان + خط نارنجی + برچسب دسته + متا + خلاصه
///   + تصاویر (حفظ نسبت، چندتصویری، لوگوی منبع) + متن کامل + کادر منبع
///   + توضیحات تکمیلی؛ شکست هوشمند صفحه مثل CondPageBreak ویندوز (۸ سانتی‌متر)
/// - صفحه آمار: کارت‌های آماری، جدول تفکیک دسته، تفکیک منطقه، وضعیت‌ها،
///   نمودار میله‌ای راست‌به‌چپ و جدول جمع‌بندی
/// - صفحه پایانی: جمع‌بندی، کادر اطلاعات، لوگو و متن پایانی

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/constants.dart';
import '../core/jalali.dart';
import '../models/models.dart';

const double _cm = 28.3465;
final PdfColor _cPrimary = PdfColor.fromInt(AppColors.primary);
final PdfColor _cSecondary = PdfColor.fromInt(AppColors.secondary);
final PdfColor _cAccent = PdfColor.fromInt(AppColors.accent);
final PdfColor _cWhite = PdfColor.fromInt(AppColors.white);
final PdfColor _cLight = PdfColor.fromInt(AppColors.lightGray);
final PdfColor _cDark = PdfColor.fromInt(AppColors.darkGray);
final PdfColor _cGray = PdfColor.fromInt(AppColors.mediumGray);
final PdfColor _cBorder = PdfColor.fromInt(AppColors.border);
final PdfColor _cRowAlt = PdfColor.fromInt(AppColors.rowAlt);
final PdfColor _cCream = PdfColor.fromInt(AppColors.creamBox);
final PdfColor _cMetaBg = PdfColor.fromInt(AppColors.metaBoxBg);
final PdfColor _cFlagGreen = PdfColor.fromInt(AppColors.flagGreen);
final PdfColor _cFlagRed = PdfColor.fromInt(AppColors.flagRed);
final PdfColor _cSubtitleOnNavy = PdfColor.fromInt(0xFFE8EDF2);
const List<String> _barColors = [
  "142D4E", "F68A32", "286F82", "2E8B57", "C83D48",
  "8A99A8", "3A4A5C", "D9741F", "7BB4C7", "A52F38",
];

/// تنظیمات تولید PDF - متناظر get_settings_dict نسخه ویندوز
class DidebanPdfConfig {
  final String unitName;
  final String organizationName;
  final String headerText;
  final String footerText;
  final bool includeIranianFlag;
  final String logoLeft;
  final String logoRight;
  final String appLogoPdf;

  const DidebanPdfConfig({
    required this.unitName,
    required this.organizationName,
    required this.headerText,
    required this.footerText,
    this.includeIranianFlag = true,
    this.logoLeft = "",
    this.logoRight = "",
    this.appLogoPdf = "",
  });

  factory DidebanPdfConfig.fromSettings(Map<String, String> s) {
    String g(String key, String def) =>
        (s[key] != null && s[key]!.trim().isNotEmpty) ? s[key]!.trim() : def;
    return DidebanPdfConfig(
      unitName: g("unit_name", "واحد پایش اخبار شهرستان خوی"),
      organizationName: g("organization_name", "سازمان"),
      headerText: g("report_header_text", AppConstants.appTitle),
      footerText: g("report_footer_text", "نرم‌افزار دیده‌بان"),
      includeIranianFlag: g("include_iranian_flag", "1") == "1",
      logoLeft: s["logo_left"] ?? "",
      logoRight: s["logo_right"] ?? "",
      appLogoPdf: s["app_logo_pdf"] ?? "",
    );
  }
}

/// داده آماده‌شده یک خبر برای PDF
class DidebanArticlePdf {
  final String title;
  final String? category;
  final String? sourceName;
  final String? sourceUrl;
  final String? location;
  final String? region;
  final String? keywords;
  final String? summary;
  final String? content;
  final String? notes;
  final int importance;
  final DateTime? publishedAt;
  final DateTime? registeredAt;
  final List<Uint8List> images;
  final Uint8List? sourceLogo;

  const DidebanArticlePdf({
    required this.title,
    this.category,
    this.sourceName,
    this.sourceUrl,
    this.location,
    this.region,
    this.keywords,
    this.summary,
    this.content,
    this.notes,
    this.importance = 3,
    this.publishedAt,
    this.registeredAt,
    this.images = const [],
    this.sourceLogo,
  });
}

/// گروه صفحه برای موتور ساخت (هر گروه = یک صفحه MultiPage)
class _PageGroup {
  final List<pw.Widget> children;
  final bool cover; // جلد: بدون حاشیه و سربرگ
  const _PageGroup(this.children, {this.cover = false});
}

class PdfService {
  pw.Font? _fontRegular;
  pw.Font? _fontBold;
  pw.Font? _fontMedium;
  bool _fontsLoaded = false;

  // ابعاد صفحه و حاشیه‌ها - متناظر ثابت‌های ویندوز
  static const PdfPageFormat _pageFormat = PdfPageFormat.a4;
  static final pw.EdgeInsets _contentMargin = pw.EdgeInsets.fromLTRB(
      2.0 * _cm, 2.5 * _cm, 2.0 * _cm, 2.0 * _cm);
  static double get _contentWidth => _pageFormat.width - 4.0 * _cm;
  /// ارتفاع مفید محتوا در هر صفحه (A4 منهای حاشیه بالا و پایین)
  static double get _contentHeight =>
      _pageFormat.height - 2.5 * _cm - 2.0 * _cm;

  // شمارش وضعیت‌ها برای آمار (از سرویس گزارش)
  Map<String, int> _statusCounts = const {};

  // لوگوی سربرگ (مشترک بین پروب و ساخت نهایی)
  Uint8List? _headerLogo;

  Future<void> _ensureFonts() async {
    if (_fontsLoaded) return;
    final regular = await rootBundle.load("assets/fonts/Vazirmatn-Regular.ttf");
    final bold = await rootBundle.load("assets/fonts/Vazirmatn-Bold.ttf");
    final medium = await rootBundle.load("assets/fonts/Vazirmatn-Medium.ttf");
    _fontRegular = pw.Font.ttf(regular);
    _fontBold = pw.Font.ttf(bold);
    _fontMedium = pw.Font.ttf(medium);
    _fontsLoaded = true;
  }

  pw.TextStyle _style({
    bool bold = false,
    bool medium = false,
    double fontSize = 10,
    PdfColor? color,
    double? lineHeight,
  }) {
    return pw.TextStyle(
      font: bold ? _fontBold : (medium ? _fontMedium : _fontRegular),
      fontSize: fontSize,
      color: color,
      height: lineHeight,
    );
  }

  // ------------------------------------------------------------------
  // ابزارهای تصویر
  // ------------------------------------------------------------------

  Future<Uint8List?> _loadImageFlexible(String value) async {
    if (value.trim().isEmpty) return null;
    final v = value.trim();
    if (v.contains("/") || v.contains("\\")) {
      final f = File(v);
      if (await f.exists()) return await f.readAsBytes();
      return null;
    }
    try {
      final bd = await rootBundle.load("assets/images/$v");
      return bd.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  /// ابعاد تصویر PNG/JPEG بدون کتابخانه کمکی
  (int, int)? _imageDims(Uint8List b) {
    if (b.length > 24 && b[0] == 0x89 && b[1] == 0x50) {
      final w = (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19];
      final h = (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23];
      if (w > 0 && h > 0) return (w, h);
      return null;
    }
    if (b.length > 4 && b[0] == 0xFF && b[1] == 0xD8) {
      int i = 2;
      while (i + 9 < b.length) {
        if (b[i] != 0xFF) {
          i++;
          continue;
        }
        final marker = b[i + 1];
        if (marker == 0xD8 || (marker >= 0xD0 && marker <= 0xD7)) {
          i += 2;
          continue;
        }
        if (i + 4 >= b.length) break;
        final segLen = (b[i + 2] << 8) | b[i + 3];
        final isSof = (marker >= 0xC0 &&
            marker <= 0xCF &&
            marker != 0xC4 &&
            marker != 0xC8 &&
            marker != 0xCC);
        if (isSof) {
          final h = (b[i + 5] << 8) | b[i + 6];
          final w = (b[i + 7] << 8) | b[i + 8];
          if (w > 0 && h > 0) return (w, h);
          return null;
        }
        i += 2 + segLen;
      }
    }
    return null;
  }

  /// تبدیل مدل خبر پایگاه‌داده به داده PDF (بارگذاری تصاویر از مسیر امن)
  Future<DidebanArticlePdf> prepareArticle(
    Article a, {
    bool includeImages = true,
    Map<String, Uint8List> sourceLogos = const {},
  }) async {
    final images = <Uint8List>[];
    if (includeImages) {
      for (final p in a.imagesList) {
        final f = File(p);
        if (await f.exists()) images.add(await f.readAsBytes());
      }
    }
    Uint8List? srcLogo;
    final srcName = a.sourceName?.trim() ?? "";
    if (srcName.isNotEmpty && sourceLogos.containsKey(srcName)) {
      srcLogo = sourceLogos[srcName];
    }
    return DidebanArticlePdf(
      title: a.title,
      category: a.categoryName,
      sourceName: a.sourceName,
      sourceUrl: a.sourceUrl,
      location: a.locationName,
      region: a.regionName,
      keywords: a.keywords,
      summary: a.summary,
      content: a.content,
      notes: a.additionalNotes,
      importance: a.importance,
      publishedAt: a.publishedAt,
      registeredAt: a.registeredAt,
      images: images,
      sourceLogo: srcLogo,
    );
  }

  // ------------------------------------------------------------------
  // متن اهمیت - متناظر _importance_text ویندوز
  // ------------------------------------------------------------------

  String _importanceText(int importance) {
    String level;
    if (importance <= 1) {
      level = "خیلی پایین";
    } else if (importance <= 2) {
      level = "پایین";
    } else if (importance <= 3) {
      level = "متوسط";
    } else if (importance <= 4) {
      level = "بالا";
    } else {
      level = "خیلی بالا";
    }
    return "$level (${toPersianDigits(importance.toString())} از ۵)";
  }

  String _periodStr(DateTime? from, DateTime? to) {
    if (from != null && to != null) {
      return "از ${jalaliStr(from)} تا ${jalaliStr(to)}";
    }
    if (from != null) return "از ${jalaliStr(from)}";
    if (to != null) return "تا ${jalaliStr(to)}";
    return "همه اخبار";
  }

  // ------------------------------------------------------------------
  // عناصر گرافیکی مشترک (پرچم، سربرگ، پابرگ)
  // ------------------------------------------------------------------

  pw.Widget _flagStrip(double height) {
    final h = height / 3.0;
    return pw.SizedBox(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(height: h, color: _cFlagGreen),
          pw.Container(height: h, color: _cWhite),
          pw.Container(height: h, color: _cFlagRed),
        ],
      ),
    );
  }

  /// سربرگ صفحات داخلی - متناظر _draw_header ویندوز
  pw.Widget _headerWidget(DidebanPdfConfig cfg) {
    final logo = _headerLogo;
    final children = <pw.Widget>[
      pw.Container(
          width: double.infinity, height: 0.5 * _cm, color: _cPrimary),
      pw.Container(
          width: double.infinity, height: 0.1 * _cm, color: _cAccent),
    ];
    if (cfg.includeIranianFlag) {
      children.add(_flagStrip(0.24 * _cm));
    }
    children.add(pw.SizedBox(height: 0.25 * _cm));
    children.add(
      pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: 2.0 * _cm),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logo != null)
              pw.Image(pw.MemoryImage(logo), height: 1.0 * _cm, width: 2.6 * _cm),
            pw.Expanded(
              child: pw.Text(
                cfg.headerText,
                textAlign: pw.TextAlign.right,
                style: _style(fontSize: 9, color: _cGray),
              ),
            ),
          ],
        ),
      ),
    );
    return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: children);
  }

  /// پابرگ صفحات داخلی - متناظر _draw_footer ویندوز («صفحه X از Y»)
  /// [contArticleNum] شماره خبری که در این صفحه ادامه دارد (نشانه «ادامه خبر N»)
  pw.Widget _footerWidget(
      DidebanPdfConfig cfg, String reportNumber, int currentPage, int totalPages,
      {int? contArticleNum}) {
    final rightText = (contArticleNum != null)
        ? "ادامه خبر ${toPersianDigits(contArticleNum.toString())}"
        : cfg.footerText;
    return pw.Padding(
      padding: pw.EdgeInsets.only(left: 2.0 * _cm, right: 2.0 * _cm),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Row(
            children: [
              pw.Expanded(child: pw.Container(height: 0.5, color: _cBorder)),
              pw.Container(width: 1.5 * _cm, height: 1.2, color: _cAccent),
            ],
          ),
          pw.SizedBox(height: 0.2 * _cm),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(reportNumber,
                    textAlign: pw.TextAlign.left,
                    style: _style(fontSize: 8.5, color: _cGray)),
              ),
              pw.Expanded(
                child: pw.Text(
                  "صفحه ${toPersianDigits(currentPage.toString())} از ${toPersianDigits(totalPages.toString())}",
                  textAlign: pw.TextAlign.center,
                  style: _style(bold: true, fontSize: 9.5, color: _cPrimary),
                ),
              ),
              pw.Expanded(
                child: pw.Text(rightText,
                    textAlign: pw.TextAlign.right,
                    style: _style(fontSize: 8.5, color: _cGray)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // بدنه صفحه جلد - متناظر _make_cover_page_drawer ویندوز
  // ------------------------------------------------------------------

  pw.Widget _coverBody(
    Map<String, Object?> info,
    DidebanPdfConfig cfg, {
    Uint8List? appLogo,
    Uint8List? rightLogo,
    Uint8List? leftLogo,
  }) {
    final reportNumber = (info["report_number"] ?? "—").toString();
    final articlesCount = (info["articles_count"] ?? 0) as int;
    final periodStr = (info["period_str"] ?? "همه اخبار").toString();
    final genDate = jalaliStr(DateTime.now());

    const logoSize = 3.2 * _cm;
    const logoMaxW = 7.0 * _cm;

    pw.Widget? appLogoWidget;
    if (appLogo != null) {
      final dims = _imageDims(appLogo);
      double w = logoMaxW;
      double h = logoSize;
      if (dims != null) {
        final ratio = dims.$1 / dims.$2;
        if (ratio > logoMaxW / logoSize) {
          w = logoMaxW;
          h = logoMaxW / ratio;
        } else {
          h = logoSize;
          w = logoSize * ratio;
        }
      }
      appLogoWidget = pw.Image(pw.MemoryImage(appLogo), width: w, height: h);
    }

    pw.Widget orgLogosRow = pw.SizedBox(height: 0);
    if (rightLogo != null || leftLogo != null) {
      const orgSize = 3.2 * _cm;
      final items = <pw.Widget>[];
      if (rightLogo != null) {
        items.add(pw.Image(pw.MemoryImage(rightLogo), width: orgSize, height: orgSize));
      }
      if (rightLogo != null && leftLogo != null) {
        items.add(pw.SizedBox(width: 2.6 * _cm));
      }
      if (leftLogo != null) {
        items.add(pw.Image(pw.MemoryImage(leftLogo), width: orgSize, height: orgSize));
      }
      orgLogosRow = pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: items,
      );
    }

    pw.Widget metaRow(String rLabel, String rValue, String lLabel, String lValue) {
      pw.Widget cell(String t, bool isLabel) {
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          child: pw.Text(
            t,
            textAlign: pw.TextAlign.right,
            style: isLabel
                ? _style(bold: true, fontSize: 10.5, color: _cPrimary)
                : _style(fontSize: 10.5, color: _cDark),
          ),
        );
      }

      return pw.Table(
        columnWidths: {
          0: pw.FixedColumnWidth(4.8 * _cm),
          1: pw.FixedColumnWidth(3.2 * _cm),
          2: pw.FixedColumnWidth(4.8 * _cm),
          3: pw.FixedColumnWidth(3.2 * _cm),
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        border: pw.TableBorder.all(color: _cBorder, width: 0.3),
        children: [
          pw.TableRow(children: [
            cell(lValue, false),
            cell(lLabel, true),
            cell(rValue, false),
            cell(rLabel, true),
          ]),
        ],
      );
    }

    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // ===== نوار بالایی سرمه‌ای =====
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              width: double.infinity,
              height: 7.5 * _cm,
              color: _cPrimary,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  if (appLogoWidget != null) appLogoWidget,
                  pw.SizedBox(height: 0.35 * _cm),
                  pw.Text("دیده‌بان",
                      textAlign: pw.TextAlign.center,
                      style: _style(bold: true, fontSize: 26, color: _cWhite)),
                  pw.SizedBox(height: 0.15 * _cm),
                  pw.Text("سامانه رصد و پایش و اثرسنجی",
                      textAlign: pw.TextAlign.center,
                      style: _style(fontSize: 11, color: _cSubtitleOnNavy)),
                  pw.Text("شهرستان خوی",
                      textAlign: pw.TextAlign.center,
                      style: _style(fontSize: 11, color: _cSubtitleOnNavy)),
                ],
              ),
            ),
            pw.Container(height: 0.2 * _cm, color: _cAccent),
            if (cfg.includeIranianFlag) _flagStrip(0.36 * _cm),
          ],
        ),
        // ===== بخش مرکزی =====
        pw.Column(
          children: [
            pw.SizedBox(height: 0.8 * _cm),
            pw.Center(
              child: pw.Container(
                width: 12 * _cm,
                height: 2.6 * _cm,
                decoration: pw.BoxDecoration(
                  color: _cCream,
                  border: pw.Border.all(color: _cAccent, width: 1.5),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Text("پایش‌نامه خبری",
                        textAlign: pw.TextAlign.center,
                        style: _style(bold: true, fontSize: 30, color: _cPrimary)),
                    pw.SizedBox(height: 2),
                    pw.Text("گزارش دوره‌ای پایش اخبار شهرستان خوی",
                        textAlign: pw.TextAlign.center,
                        style: _style(fontSize: 11, color: _cSecondary)),
                  ],
                ),
              ),
            ),
            pw.SizedBox(height: 0.7 * _cm),
            orgLogosRow,
            pw.SizedBox(height: 0.8 * _cm),
            pw.Padding(
              padding: pw.EdgeInsets.symmetric(horizontal: 2.5 * _cm),
              child: pw.Column(
                children: [
                  pw.Container(
                      width: double.infinity, color: _cAccent, height: 0.15 * _cm),
                  pw.Container(
                    width: double.infinity,
                    decoration: pw.BoxDecoration(
                      color: _cMetaBg,
                      border: pw.Border(
                        left: pw.BorderSide(color: _cBorder, width: 0.5),
                        right: pw.BorderSide(color: _cBorder, width: 0.5),
                        bottom: pw.BorderSide(color: _cBorder, width: 0.5),
                      ),
                    ),
                    padding: pw.EdgeInsets.symmetric(vertical: 0.6 * _cm),
                    child: pw.Column(
                      children: [
                        pw.Text("مشخصات گزارش",
                            textAlign: pw.TextAlign.center,
                            style: _style(bold: true, fontSize: 12.5, color: _cPrimary)),
                        pw.SizedBox(height: 0.5 * _cm),
                        metaRow("شماره گزارش:", reportNumber, "تعداد اخبار:",
                            "${toPersianDigits(articlesCount.toString())} خبر"),
                        pw.SizedBox(height: 0.3 * _cm),
                        metaRow("بازه زمانی:", periodStr, "تاریخ تهیه:", genDate),
                        pw.SizedBox(height: 0.3 * _cm),
                        metaRow("واحد سازمانی:", cfg.unitName, "نرم‌افزار:",
                            AppConstants.appVersionFa),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // ===== نوار پایانی سرمه‌ای =====
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (cfg.includeIranianFlag) _flagStrip(0.3 * _cm),
            pw.Container(height: 0.15 * _cm, color: _cAccent),
            pw.Container(
              width: double.infinity,
              height: 3.2 * _cm,
              color: _cPrimary,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text(
                    "این گزارش به‌صورت کاملاً آفلاین و با حفظ محرمانگی اطلاعات تولید شده است.",
                    textAlign: pw.TextAlign.center,
                    style: _style(fontSize: 9, color: _cWhite)),
                  pw.SizedBox(height: 0.25 * _cm),
                  pw.Text(AppConstants.appTitle,
                      textAlign: pw.TextAlign.center,
                      style: _style(bold: true, fontSize: 10, color: _cAccent)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  pw.Page _coverPage(
    Map<String, Object?> info,
    DidebanPdfConfig cfg, {
    Uint8List? appLogo,
    Uint8List? rightLogo,
    Uint8List? leftLogo,
  }) {
    return pw.Page(
      pageFormat: _pageFormat,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: _coverBody(info, cfg,
            appLogo: appLogo, rightLogo: rightLogo, leftLogo: leftLogo),
      ),
    );
  }

  // ------------------------------------------------------------------
  // بخش فهرست مطالب - متناظر _build_toc_section ویندوز
  // ------------------------------------------------------------------

  List<pw.Widget> _tocWidgets(List<DidebanArticlePdf> articles, List<int> articlePages) {
    final widgets = <pw.Widget>[];
    widgets.add(pw.Text("فهرست مطالب",
        textAlign: pw.TextAlign.right,
        style: _style(bold: true, fontSize: 18, color: _cPrimary)));
    widgets.add(pw.SizedBox(height: 0.2 * _cm));
    widgets.add(pw.Container(height: 3, color: _cAccent));
    widgets.add(pw.SizedBox(height: 0.5 * _cm));

    pw.Widget headerCell(String t) => pw.Text(t,
        textAlign: pw.TextAlign.center,
        style: _style(bold: true, fontSize: 10, color: _cWhite));

    pw.Widget cellText(String t, {pw.TextAlign align = pw.TextAlign.right}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: pw.Text(t,
              textAlign: align,
              style: _style(fontSize: 9.5, color: _cDark, lineHeight: 1.3)),
        );

    List<pw.TableRow> chunkHeaderRows() => [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _cPrimary),
            children: [
              headerCell("صفحه"),
              headerCell("تاریخ انتشار"),
              headerCell("دسته‌بندی"),
              headerCell("عنوان خبر"),
              headerCell("ردیف"),
            ],
          ),
          // خط نارنجی زیر سربرگ - در هر بخش تکرار می‌شود
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _cAccent),
            children: List.generate(5, (_) => pw.SizedBox(height: 1.5)),
          ),
        ];

    // قطعه‌بندی فهرست: هر قطعه سربرگ خودش را دارد تا در صفحات ادامه‌دار
    // سربرگ جدول تکرار شود و جدول در محل نامناسب نشکند (بخش ۳ مأموریت)
    const chunkSize = 12;
    final totalChunks = (articles.length / chunkSize).ceil();

    for (int c = 0; c < totalChunks; c++) {
      final rows = chunkHeaderRows();
      final start = c * chunkSize;
      final end = (start + chunkSize > articles.length)
          ? articles.length
          : start + chunkSize;
      for (int i = start; i < end; i++) {
        final a = articles[i];
        final pageStr = (i < articlePages.length && articlePages[i] > 0)
            ? toPersianDigits(articlePages[i].toString())
            : "—";
        String title = a.title;
        if (title.length > 80) title = "${title.substring(0, 80)}...";
        rows.add(pw.TableRow(
          decoration: pw.BoxDecoration(color: i % 2 == 1 ? _cRowAlt : _cWhite),
          children: [
            cellText(pageStr, align: pw.TextAlign.center),
            cellText(jalaliStr(a.publishedAt ?? a.registeredAt),
                align: pw.TextAlign.center),
            cellText(a.category ?? "—"),
            cellText(title),
            cellText(toPersianDigits((i + 1).toString()),
                align: pw.TextAlign.center),
          ],
        ));
      }
      if (c > 0) {
        // ادامه فهرست در قطعه جدید
        widgets.add(pw.Text("ادامه فهرست مطالب",
            textAlign: pw.TextAlign.right,
            style: _style(bold: true, fontSize: 12, color: _cPrimary)));
        widgets.add(pw.SizedBox(height: 0.2 * _cm));
      }
      widgets.add(
        pw.Table(
          border: pw.TableBorder.all(color: _cBorder, width: 0.4),
          columnWidths: {
            0: pw.FixedColumnWidth(1.5 * _cm),
            1: pw.FixedColumnWidth(2.5 * _cm),
            2: pw.FixedColumnWidth(4.0 * _cm),
            3: pw.FlexColumnWidth(1),
            4: pw.FixedColumnWidth(1.2 * _cm),
          },
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: rows,
        ),
      );
      if (c < totalChunks - 1) {
        widgets.add(pw.SizedBox(height: 0.6 * _cm));
      }
    }
    widgets.add(pw.SizedBox(height: 1.0 * _cm));
    return widgets;
  }

  // ------------------------------------------------------------------
  // بخش خبر - متناظر _build_article_section ویندوز
  // ------------------------------------------------------------------

  List<pw.Widget> _articleWidgets(
    DidebanArticlePdf a,
    int articleNum,
    DidebanPdfConfig cfg, {
    required bool includeImages,
    required String template,
  }) {
    final widgets = <pw.Widget>[];

    // ----- نوار عنوان سرمه‌ای + شماره خبر -----
    widgets.add(
      pw.Container(
        color: _cPrimary,
        padding: pw.EdgeInsets.symmetric(horizontal: 0.35 * _cm, vertical: 0.35 * _cm),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Expanded(
              child: pw.Text(
                a.title,
                textAlign: pw.TextAlign.right,
                style: _style(bold: true, fontSize: 14, color: _cWhite, lineHeight: 1.4),
              ),
            ),
            pw.SizedBox(width: 0.3 * _cm),
            pw.SizedBox(
              width: 1.7 * _cm,
              child: pw.Text(
                "خبر ${toPersianDigits(articleNum.toString())}",
                textAlign: pw.TextAlign.right,
                style: _style(bold: true, fontSize: 11, color: _cAccent),
              ),
            ),
          ],
        ),
      ),
    );
    widgets.add(pw.Container(height: 2, color: _cAccent));
    widgets.add(pw.SizedBox(height: 0.3 * _cm));

    // ----- برچسب دسته + متا + لوگوی منبع -----
    final metaParts = <String>[];
    if ((a.sourceName ?? "").trim().isNotEmpty) metaParts.add("منبع: ${a.sourceName}");
    metaParts.add("تاریخ انتشار: ${jalaliStr(a.publishedAt ?? a.registeredAt)}");
    metaParts.add("تاریخ ثبت: ${jalaliDateTime(a.registeredAt)}");
    if ((a.region ?? "").trim().isNotEmpty) metaParts.add("منطقه: ${a.region}");

    widgets.add(
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            child: pw.Text(metaParts.join("    "),
                textAlign: pw.TextAlign.right,
                style: _style(fontSize: 9, color: _cGray)),
          ),
          if (a.sourceLogo != null)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6),
              child: pw.Image(pw.MemoryImage(a.sourceLogo!),
                  height: 0.8 * _cm, width: 1.6 * _cm),
            ),
          pw.Container(
            width: 3.5 * _cm,
            padding: pw.EdgeInsets.symmetric(vertical: 0.14 * _cm),
            decoration: pw.BoxDecoration(color: _cSecondary),
            child: pw.Text(a.category ?? "بدون دسته",
                textAlign: pw.TextAlign.center,
                style: _style(bold: true, fontSize: 9, color: _cWhite)),
          ),
        ],
      ),
    );
    widgets.add(pw.SizedBox(height: 0.4 * _cm));

    // ----- خلاصه خبر (قالب استاندارد/خلاصه) -----
    final summary = (a.summary ?? "").trim();
    if (summary.isNotEmpty && template != "detailed") {
      widgets.add(pw.Text("خلاصه خبر",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)));
      widgets.add(pw.SizedBox(height: 0.15 * _cm));
      widgets.add(
        pw.Container(
          width: double.infinity,
          decoration: pw.BoxDecoration(
            color: _cLight,
            border: pw.Border(left: pw.BorderSide(color: _cAccent, width: 3)),
          ),
          padding: pw.EdgeInsets.fromLTRB(0.35 * _cm, 0.28 * _cm, 0.15 * _cm, 0.28 * _cm),
          child: pw.Text(summary,
              textAlign: pw.TextAlign.right,
              style: _style(fontSize: 10, color: _cDark, lineHeight: 1.6)),
        ),
      );
      widgets.add(pw.SizedBox(height: 0.3 * _cm));
    }

    // ----- تصاویر خبر (حفظ نسبت، حداکثر ارتفاع ۸ سانتی‌متر) -----
    if (includeImages) {
      for (final imgBytes in a.images) {
        final dims = _imageDims(imgBytes);
        double w = _contentWidth;
        double h = 8 * _cm;
        if (dims != null) {
          final ratio = dims.$1 / dims.$2;
          if (ratio > _contentWidth / (8 * _cm)) {
            w = _contentWidth;
            h = _contentWidth / ratio;
          } else {
            h = 8 * _cm;
            w = 8 * _cm * ratio;
          }
        }
        widgets.add(pw.Center(
            child: pw.Image(pw.MemoryImage(imgBytes), width: w, height: h)));
        widgets.add(pw.SizedBox(height: 0.2 * _cm));
      }
    }

    // ----- متن کامل خبر (قالب استاندارد/تفصیلی) -----
    final content = (a.content ?? "").trim();
    if (content.isNotEmpty && template != "summary") {
      widgets.add(pw.Text("متن کامل خبر",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)));
      widgets.add(pw.SizedBox(height: 0.1 * _cm));
      final paragraphs =
          content.split("\n").map((s) => s.trim()).where((s) => s.isNotEmpty);
      for (final p in paragraphs) {
        widgets.add(pw.Text(p,
            textAlign: pw.TextAlign.right,
            style: _style(fontSize: 10.5, color: _cDark, lineHeight: 1.71)));
        widgets.add(pw.SizedBox(height: 0.18 * _cm));
      }
      widgets.add(pw.SizedBox(height: 0.15 * _cm));
    }

    // ----- کادر اطلاعات منبع (برچسب راست، مقدار چپ) -----
    /// مقدارهای لاتین (لینک) در محیط LTR رندر می‌شوند تا ترتیب حروف
    /// و اسلش‌های URL معکوس نشود (بخش ۷ مأموریت)
    pw.Widget valueCell(String value) {
      final isLatinUrl = value.contains("://") ||
          RegExp(r'^[A-Za-z0-9@._\-:/?=&%+#~ ]+$').hasMatch(value);
      if (value.isEmpty) {
        return pw.Text("—",
            textAlign: pw.TextAlign.right,
            style: _style(fontSize: 9, color: _cDark));
      }
      if (isLatinUrl) {
        return pw.Directionality(
          textDirection: pw.TextDirection.ltr,
          child: pw.Text(value,
              textAlign: pw.TextAlign.left,
              style: _style(fontSize: 9, color: _cSecondary)),
        );
      }
      return pw.Text(value,
          textAlign: pw.TextAlign.right,
          style: _style(fontSize: 9, color: _cDark));
    }

    pw.TableRow srcRow(String label, String value) {
      return pw.TableRow(
        children: [
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(horizontal: 0.28 * _cm, vertical: 0.16 * _cm),
            child: valueCell(value),
          ),
          pw.Container(
            decoration: pw.BoxDecoration(
              color: _cLight,
              border: pw.Border(right: pw.BorderSide(color: _cAccent, width: 2)),
            ),
            padding: pw.EdgeInsets.symmetric(horizontal: 0.28 * _cm, vertical: 0.16 * _cm),
            child: pw.Text(label,
                textAlign: pw.TextAlign.right,
                style: _style(bold: true, fontSize: 9, color: _cPrimary)),
          ),
        ],
      );
    }

    widgets.add(
      pw.Table(
        border: pw.TableBorder.all(color: _cBorder, width: 0.3),
        columnWidths: {
          0: pw.FlexColumnWidth(1),
          1: pw.FixedColumnWidth(3.5 * _cm),
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          srcRow("منبع خبر:", a.sourceName ?? ""),
          srcRow("آدرس منبع:", a.sourceUrl ?? ""),
          srcRow("موقعیت:", a.location ?? ""),
          srcRow("منطقه:", a.region ?? ""),
          srcRow("کلیدواژه‌ها:", a.keywords ?? ""),
          srcRow("سطح اهمیت:", _importanceText(a.importance)),
        ],
      ),
    );
    widgets.add(pw.SizedBox(height: 0.3 * _cm));

    // ----- توضیحات تکمیلی -----
    final notes = (a.notes ?? "").trim();
    if (notes.isNotEmpty) {
      widgets.add(pw.Text("توضیحات تکمیلی",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)));
      widgets.add(pw.SizedBox(height: 0.15 * _cm));
      widgets.add(
        pw.Container(
          width: double.infinity,
          decoration: pw.BoxDecoration(
            color: _cCream,
            border: pw.Border(left: pw.BorderSide(color: _cAccent, width: 3)),
          ),
          padding: pw.EdgeInsets.fromLTRB(0.35 * _cm, 0.28 * _cm, 0.15 * _cm, 0.28 * _cm),
          child: pw.Text(notes,
              textAlign: pw.TextAlign.right,
              style: _style(fontSize: 9.5, color: _cDark, lineHeight: 1.6)),
        ),
      );
    }

    return widgets;
  }

  // ------------------------------------------------------------------
  // بخش آمار - متناظر _build_stats_section ویندوز
  // ------------------------------------------------------------------

  pw.Widget _statCard(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _cBorder, width: 0.5)),
        child: pw.Column(
          children: [
            pw.Container(
              width: double.infinity,
              color: color,
              padding: pw.EdgeInsets.symmetric(vertical: 0.21 * _cm),
              child: pw.Text(label,
                  textAlign: pw.TextAlign.center,
                  style: _style(bold: true, fontSize: 9, color: _cWhite)),
            ),
            pw.Container(
              width: double.infinity,
              color: _cWhite,
              padding: pw.EdgeInsets.symmetric(vertical: 0.35 * _cm),
              child: pw.Text(value,
                  textAlign: pw.TextAlign.center,
                  style: _style(bold: true, fontSize: 18, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _labeledTable({
    required List<String> headers,
    required List<double?> widths,
    required List<pw.TableRow> bodyRows,
    pw.TableRow? totalRow,
  }) {
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _cPrimary),
        children: [
          for (final h in headers)
            pw.Text(h,
                textAlign: pw.TextAlign.center,
                style: _style(bold: true, fontSize: 10, color: _cWhite)),
        ],
      ),
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _cAccent),
        children: List.generate(headers.length, (_) => pw.SizedBox(height: 1.5)),
      ),
      ...bodyRows,
      if (totalRow != null) totalRow,
    ];
    final colWidths = <int, pw.TableColumnWidth>{};
    for (int i = 0; i < headers.length; i++) {
      final w = (i < widths.length) ? widths[i] : null;
      colWidths[i] = (w == null) ? pw.FlexColumnWidth(1) : pw.FixedColumnWidth(w);
    }
    return pw.Table(
      border: pw.TableBorder.all(color: _cBorder, width: 0.4),
      columnWidths: colWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  pw.Widget _bodyCell(String t, {pw.TextAlign align = pw.TextAlign.right}) =>
      pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: 0.18 * _cm, vertical: 0.18 * _cm),
        child: pw.Text(t,
            textAlign: align, style: _style(fontSize: 9.5, color: _cDark)),
      );

  pw.Widget _bodyCellStyled(String t,
      {pw.TextAlign align = pw.TextAlign.center}) {
    return pw.Container(
      color: _cPrimary,
      padding: pw.EdgeInsets.symmetric(horizontal: 0.18 * _cm, vertical: 0.22 * _cm),
      child: pw.Text(t,
          textAlign: align,
          style: _style(bold: true, fontSize: 10, color: _cWhite)),
    );
  }

  /// نمودار میله‌ای راست‌به‌چپ - متناظر CategoryBarChart ویندوز
  pw.Widget _categoryBarChart(List<(String, int)> items, int total) {
    const labelW = 4.2 * _cm;
    const valueW = 2.6 * _cm;
    final maxBar = _contentWidth - labelW - valueW - 12;
    int maxCount = 1;
    for (final e in items) {
      if (e.$2 > maxCount) maxCount = e.$2;
    }

    final rows = <pw.Widget>[];
    for (int i = 0; i < items.length; i++) {
      final name = items[i].$1;
      final count = items[i].$2;
      double barLen = maxBar * (count / maxCount);
      if (barLen < 2) barLen = 2;
      if (barLen > maxBar) barLen = maxBar;
      String label = name;
      if (label.length > 22) label = "${label.substring(0, 22)}…";
      final color = PdfColor.fromInt(
          int.parse("FF${_barColors[i % _barColors.length]}", radix: 16));
      final pct = total > 0 ? (count / total * 100).toStringAsFixed(1) : "0.0";
      rows.add(
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: valueW,
                child: pw.Text(
                  "${toPersianDigits(count.toString())} (${toPersianDigits(pct)}٪)",
                  textAlign: pw.TextAlign.left,
                  style: _style(fontSize: 8.5, color: _cDark),
                ),
              ),
              pw.Container(width: barLen, height: 0.46 * _cm, color: color),
              pw.Expanded(child: pw.SizedBox()),
              pw.SizedBox(
                width: labelW,
                child: pw.Text(label,
                    textAlign: pw.TextAlign.right,
                    style: _style(fontSize: 9, color: _cDark)),
              ),
            ],
          ),
        ),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text("سهم هر دسته‌بندی از کل اخبار گزارش",
            textAlign: pw.TextAlign.center,
            style: _style(bold: true, fontSize: 11, color: _cPrimary)),
        pw.SizedBox(height: 0.3 * _cm),
        ...rows,
        pw.SizedBox(height: 0.15 * _cm),
        pw.Row(
          children: [
            pw.Expanded(child: pw.SizedBox()),
            pw.Text("تعداد اخبار",
                textAlign: pw.TextAlign.right,
                style: _style(fontSize: 8, color: _cGray)),
            pw.SizedBox(width: labelW),
          ],
        ),
      ],
    );
  }

  /// داده‌های آماری مشترک بین بلوک‌ها
  (Map<String, int>, Map<String, int>, Set<String>) _statsData(
      List<DidebanArticlePdf> articles) {
    final catCounts = <String, int>{};
    final regionCounts = <String, int>{};
    final sourceSet = <String>{};
    for (final a in articles) {
      final cat = (a.category ?? "").trim();
      final catKey = cat.isEmpty ? "بدون دسته" : cat;
      catCounts[catKey] = (catCounts[catKey] ?? 0) + 1;
      final reg = (a.region ?? "").trim();
      final regKey = reg.isEmpty ? "بدون منطقه" : reg;
      regionCounts[regKey] = (regionCounts[regKey] ?? 0) + 1;
      final src = (a.sourceName ?? "").trim();
      if (src.isNotEmpty) sourceSet.add(src);
    }
    return (catCounts, regionCounts, sourceSet);
  }

  /// بلوک‌های بخش آمار - هر بلوک یکپارچه نگه داشته می‌شود تا جدول‌ها در محل
  /// نامناسب شکسته نشوند و چند ردیف تنها در صفحه جدید نیفتند (بخش ۵ مأموریت).
  /// هر عضو یک «سازنده» است که در هر بار ساخت، ویجت تازه می‌سازد.
  List<List<pw.Widget> Function()> _statsBlocks(
      List<DidebanArticlePdf> articles) {
    return [
      () => _statsHeaderBlock(articles),
      () => _statsCatBlock(articles),
      () => _statsRegionBlock(articles),
      () => _statsStatusBlock(articles),
      () => _statsChartBlock(articles),
      () => _statsSummaryBlock(articles),
    ];
  }

  /// بلوک ۱: عنوان بخش + کارت‌های آماری
  List<pw.Widget> _statsHeaderBlock(List<DidebanArticlePdf> articles) {
    final (catCounts, _, _) = _statsData(articles);
    final total = articles.length;
    final approved = _statusCounts["approved"] ?? 0;
    final pending = _statusCounts["pending"] ?? 0;
    return [
      pw.Text("تحلیل و آمار گزارش",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 18, color: _cPrimary)),
      pw.SizedBox(height: 0.2 * _cm),
      pw.Container(height: 3, color: _cAccent),
      pw.SizedBox(height: 0.5 * _cm),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _statCard("تعداد کل اخبار", toPersianDigits(total.toString()), _cPrimary),
          _statCard("تأییدشده", toPersianDigits(approved.toString()), _cAccent),
          _statCard(
              "در انتظار بررسی", toPersianDigits(pending.toString()), _cSecondary),
          _statCard("تعداد دسته‌ها",
              toPersianDigits(catCounts.keys.length.toString()), _cDark),
        ],
      ),
    ];
  }

  /// بلوک ۲: جدول تفکیک دسته‌بندی (عنوان + جدول یکپارچه)
  List<pw.Widget> _statsCatBlock(List<DidebanArticlePdf> articles) {
    final (catCounts, _, _) = _statsData(articles);
    final total = articles.length;
    final catItems = catCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final catBody = <pw.TableRow>[];
    for (int i = 0; i < catItems.length; i++) {
      final pct = total > 0 ? catItems[i].value / total * 100 : 0.0;
      catBody.add(pw.TableRow(
        decoration: pw.BoxDecoration(color: i % 2 == 1 ? _cRowAlt : _cWhite),
        children: [
          _bodyCell(toPersianDigits("${pct.toStringAsFixed(1)}%"),
              align: pw.TextAlign.center),
          _bodyCell(toPersianDigits(catItems[i].value.toString()),
              align: pw.TextAlign.center),
          _bodyCell(catItems[i].key),
          _bodyCell(toPersianDigits((i + 1).toString()),
              align: pw.TextAlign.center),
        ],
      ));
    }
    return [
      pw.Text("تفکیک اخبار به دسته‌بندی",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)),
      pw.SizedBox(height: 0.1 * _cm),
      _labeledTable(
        headers: const ["درصد", "تعداد", "دسته‌بندی", "ردیف"],
        widths: [2.5 * _cm, 2.5 * _cm, 8 * _cm, null],
        bodyRows: catBody,
        totalRow: pw.TableRow(
          children: [
            _bodyCellStyled("۱۰۰٪"),
            _bodyCellStyled(toPersianDigits(total.toString())),
            _bodyCellStyled("جمع", align: pw.TextAlign.right),
            _bodyCellStyled("—"),
          ],
        ),
      ),
      pw.SizedBox(height: 0.25 * _cm),
    ];
  }

  /// بلوک ۳: جدول تفکیک جغرافیایی (عنوان + جدول یکپارچه)
  List<pw.Widget> _statsRegionBlock(List<DidebanArticlePdf> articles) {
    final (_, regionCounts, _) = _statsData(articles);
    final total = articles.length;
    final regItems = regionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (regItems.isEmpty) return [pw.SizedBox(height: 0)];
    final regBody = <pw.TableRow>[];
    for (int i = 0; i < regItems.length; i++) {
      final pct = total > 0 ? regItems[i].value / total * 100 : 0.0;
      regBody.add(pw.TableRow(
        decoration: pw.BoxDecoration(color: i % 2 == 1 ? _cRowAlt : _cWhite),
        children: [
          _bodyCell(toPersianDigits("${pct.toStringAsFixed(1)}%"),
              align: pw.TextAlign.center),
          _bodyCell(toPersianDigits(regItems[i].value.toString()),
              align: pw.TextAlign.center),
          _bodyCell(regItems[i].key),
        ],
      ));
    }
    return [
      pw.Text("تفکیک جغرافیایی اخبار",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)),
      pw.SizedBox(height: 0.1 * _cm),
      _labeledTable(
        headers: const ["درصد", "تعداد", "منطقه"],
        widths: [2.5 * _cm, 2.5 * _cm, null],
        bodyRows: regBody,
      ),
      pw.SizedBox(height: 0.25 * _cm),
    ];
  }

  /// بلوک ۴: جدول وضعیت‌ها (عنوان + جدول یکپارچه)
  List<pw.Widget> _statsStatusBlock(List<DidebanArticlePdf> articles) {
    final total = articles.length;
    const statusKeys = {
      "approved": "تأییدشده",
      "pending": "در انتظار بررسی",
      "rejected": "ردشده",
      "draft": "پیش‌نویس",
    };
    final statusBody = <pw.TableRow>[];
    int sIdx = 0;
    for (final e in statusKeys.entries) {
      final c = _statusCounts[e.key] ?? 0;
      final pct = total > 0 ? c / total * 100 : 0.0;
      statusBody.add(pw.TableRow(
        decoration: pw.BoxDecoration(color: sIdx % 2 == 1 ? _cRowAlt : _cWhite),
        children: [
          _bodyCell(e.value),
          _bodyCell(toPersianDigits(c.toString()), align: pw.TextAlign.center),
          _bodyCell(toPersianDigits("${pct.toStringAsFixed(1)}%"),
              align: pw.TextAlign.center),
        ],
      ));
      sIdx++;
    }
    return [
      pw.Text("تفکیک به وضعیت",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)),
      pw.SizedBox(height: 0.1 * _cm),
      _labeledTable(
        headers: const ["وضعیت", "تعداد", "درصد"],
        widths: [7 * _cm, 4 * _cm, null],
        bodyRows: statusBody,
      ),
      pw.SizedBox(height: 0.25 * _cm),
    ];
  }

  /// بلوک ۵: نمودار سهم دسته‌بندی‌ها (عنوان + نمودار یکپارچه)
  List<pw.Widget> _statsChartBlock(List<DidebanArticlePdf> articles) {
    final (catCounts, _, _) = _statsData(articles);
    final total = articles.length;
    final catItems = catCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (catItems.isEmpty) return [pw.SizedBox(height: 0)];
    final chartItems = <(String, int)>[];
    for (final e in catItems.take(10)) {
      chartItems.add((e.key, e.value));
    }
    return [
      pw.Text("نمودار سهم دسته‌بندی‌ها",
          textAlign: pw.TextAlign.right,
          style: _style(bold: true, fontSize: 10, color: _cPrimary)),
      pw.SizedBox(height: 0.15 * _cm),
      _categoryBarChart(chartItems, total),
      pw.SizedBox(height: 0.25 * _cm),
    ];
  }

  /// بلوک ۶: جدول جمع‌بندی نهایی (یکپارچه)
  List<pw.Widget> _statsSummaryBlock(List<DidebanArticlePdf> articles) {
    final (catCounts, _, sourceSet) = _statsData(articles);
    final total = articles.length;
    final approved = _statusCounts["approved"] ?? 0;
    return [
      _labeledTable(
        headers: const ["مقدار", "جمع‌بندی نهایی"],
        widths: [7 * _cm, null],
        bodyRows: [
          pw.TableRow(children: [
            _bodyCell(toPersianDigits(total.toString()),
                align: pw.TextAlign.center),
            _bodyCell("کل اخبار گزارش"),
          ]),
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _cRowAlt),
            children: [
              _bodyCell(toPersianDigits(catCounts.keys.length.toString()),
                  align: pw.TextAlign.center),
              _bodyCell("دسته‌بندی‌های فعال"),
            ],
          ),
          pw.TableRow(children: [
            _bodyCell(toPersianDigits(sourceSet.length.toString()),
                align: pw.TextAlign.center),
            _bodyCell("منابع خبری"),
          ]),
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _cRowAlt),
            children: [
              _bodyCell(
                  toPersianDigits(
                      "${(total > 0 ? approved / total * 100 : 0).toStringAsFixed(1)}%"),
                  align: pw.TextAlign.center),
              _bodyCell("نسبت تأییدشده"),
            ],
          ),
        ],
      ),
    ];
  }

  // ------------------------------------------------------------------
  // صفحه پایانی - متناظر _build_final_section ویندوز
  // ------------------------------------------------------------------

  List<pw.Widget> _finalWidgets(
    DidebanPdfConfig cfg,
    Map<String, Object?> info,
    List<DidebanArticlePdf> articles, {
    Uint8List? appLogo,
  }) {
    final total = articles.length;
    final approved = _statusCounts["approved"] ?? 0;
    final reportNumber = (info["report_number"] ?? "—").toString();

    final widgets = <pw.Widget>[];
    widgets.add(pw.SizedBox(height: 1.6 * _cm));
    widgets.add(pw.Text("جمع‌بندی گزارش",
        textAlign: pw.TextAlign.center,
        style: _style(bold: true, fontSize: 18, color: _cPrimary)));
    widgets.add(pw.SizedBox(height: 0.3 * _cm));
    widgets.add(pw.Center(child: pw.Container(width: 6 * _cm, height: 3, color: _cAccent)));
    widgets.add(pw.SizedBox(height: 0.7 * _cm));

    final summaryText =
        "این پایش‌نامه خبری توسط نرم‌افزار دیده‌بان تولید شده است. در این گزارش، مجموعاً ${toPersianDigits(total.toString())} خبر مورد بررسی قرار گرفته است که ${toPersianDigits(approved.toString())} خبر آن در وضعیت تأییدشده قرار دارند. تمامی اطلاعات این گزارش بر اساس داده‌های واقعی ثبت‌شده در پایگاه‌داده سامانه دیده‌بان و در بازه زمانی مشخص‌شده تهیه شده است.";
    widgets.add(pw.Text(summaryText,
        textAlign: pw.TextAlign.right,
        style: _style(fontSize: 11, color: _cDark, lineHeight: 1.8)));
    widgets.add(pw.SizedBox(height: 0.6 * _cm));

    pw.TableRow metaRow(String label, String value) {
      return pw.TableRow(
        children: [
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(horizontal: 0.5 * _cm, vertical: 0.3 * _cm),
            child: pw.Text(value,
                textAlign: pw.TextAlign.right,
                style: _style(fontSize: 10.5, color: _cDark)),
          ),
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(right: pw.BorderSide(color: _cAccent, width: 3)),
            ),
            padding: pw.EdgeInsets.symmetric(horizontal: 0.3 * _cm, vertical: 0.3 * _cm),
            child: pw.Text(label,
                textAlign: pw.TextAlign.right,
                style: _style(bold: true, fontSize: 10.5, color: _cPrimary)),
          ),
        ],
      );
    }

    widgets.add(
      pw.Table(
        border: pw.TableBorder.all(color: _cBorder, width: 0.3),
        columnWidths: {
          0: pw.FlexColumnWidth(1),
          1: pw.FixedColumnWidth(4 * _cm),
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          metaRow("شماره گزارش:", reportNumber),
          metaRow("تاریخ تهیه:", jalaliStr(DateTime.now())),
          metaRow("تعداد اخبار:", "${toPersianDigits(total.toString())} خبر"),
          metaRow("واحد سازمانی:", cfg.unitName),
        ],
      ),
    );
    widgets.add(pw.SizedBox(height: 1.0 * _cm));

    final notesText =
        "این گزارش به‌صورت کاملاً آفلاین و با حفظ محرمانگی اطلاعات تولید شده است. هیچ داده‌ای به سرور خارجی ارسال نشده و تمام عملیات در سیستم محلی انجام شده است. برای رفع اشکال یا ارتقاء نرم‌افزار می‌توانید با واحد پایش اخبار تماس بگیرید.";
    widgets.add(pw.Text(notesText,
        textAlign: pw.TextAlign.right,
        style: _style(fontSize: 11, color: _cDark, lineHeight: 1.8)));
    widgets.add(pw.SizedBox(height: 1.2 * _cm));

    if (appLogo != null) {
      final dims = _imageDims(appLogo);
      double w = 5 * _cm;
      double h = 2.5 * _cm;
      if (dims != null) {
        final ratio = dims.$1 / dims.$2;
        const maxW = 5.0 * _cm;
        const maxH = 2.5 * _cm;
        if (ratio > maxW / maxH) {
          w = maxW;
          h = maxW / ratio;
        } else {
          h = maxH;
          w = maxH * ratio;
        }
      }
      widgets.add(pw.Center(child: pw.Image(pw.MemoryImage(appLogo), width: w, height: h)));
    }
    widgets.add(pw.SizedBox(height: 0.35 * _cm));
    widgets.add(pw.Text(AppConstants.appTitle,
        textAlign: pw.TextAlign.center,
        style: _style(bold: true, fontSize: 10.5, color: _cPrimary)));
    widgets.add(pw.SizedBox(height: 0.15 * _cm));
    // نام سازنده فقط در صفحه «درباره ما» داخل نرم‌افزار نمایش داده می‌شود
    // و طبق قانون مأموریت در هیچ بخش PDF درج نمی‌گردد.
    widgets.add(pw.Text(AppConstants.appVersionFa,
        textAlign: pw.TextAlign.center,
        style: _style(fontSize: 9, color: _cGray)));

    // همه عناصر صفحه پایانی در یک Column تمام‌عرض (stretc‌h) تا وسط‌چین
    // واقعی مثل نسخه ویندوز رعایت شود (رفتار shrink-wrap در RTL اصلاح می‌شود)
    return [
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: widgets,
      ),
    ];
  }

  // ------------------------------------------------------------------
  // موتور ساخت دو-پاس: پروب صفحه‌ای + ساخت نهایی
  // ------------------------------------------------------------------

  int _probeMax = 0;

  Future<int> _probe(
      List<_PageGroup> groups, DidebanPdfConfig cfg, String reportNumber) async {
    final doc = pw.Document();
    _probeMax = 0;
    for (final g in groups) {
      doc.addPage(
        pw.MultiPage(
          pageFormat: _pageFormat,
          margin: g.cover ? pw.EdgeInsets.zero : _contentMargin,
          maxPages: 800,
          header: g.cover ? null : (ctx) => _headerWidget(cfg),
          footer: g.cover
              ? null
              : (ctx) {
                  if (ctx.pageNumber > _probeMax) _probeMax = ctx.pageNumber;
                  return _footerWidget(cfg, reportNumber, ctx.pageNumber, 0);
                },
          build: (ctx) => [
            for (final w in g.children)
              pw.Directionality(textDirection: pw.TextDirection.rtl, child: w),
          ],
        ),
      );
    }
    await doc.save();
    return _probeMax;
  }

  /// ساخت گروه‌های صفحه - بین پروب و ساخت نهایی مشترک است تا چیدمان دقیقا یکی باشد
  List<_PageGroup> _buildGroups(
    List<DidebanArticlePdf> articles,
    DidebanPdfConfig cfg, {
    required Map<String, Object?> info,
    required Uint8List? appLogo,
    required Uint8List? rightLogo,
    required Uint8List? leftLogo,
    required bool includeImages,
    required bool includeToc,
    required String template,
    required List<bool> breaks,
    int articleCount = -1, // تعداد اخبار در پروب (پیش‌فرض همه)
    List<pw.Widget> extraAfter = const [], // گروه‌های آمار/پایانی در ساخت نهایی
  }) {
    final groups = <_PageGroup>[
      _PageGroup([
        _coverBody(info, cfg,
            appLogo: appLogo, rightLogo: rightLogo, leftLogo: leftLogo)
      ], cover: true),
    ];

    final n = (articleCount < 0) ? articles.length : articleCount;
    final tocChildren =
        (includeToc && articles.isNotEmpty) ? _tocWidgets(articles, _tocPages) : <pw.Widget>[];

    List<pw.Widget> run = <pw.Widget>[];
    if (tocChildren.isNotEmpty && n > 0) {
      run.addAll(tocChildren);
      run.add(pw.SizedBox(height: 1.0 * _cm));
    }
    for (int k = 0; k < n; k++) {
      if (k > 0 && k < breaks.length && breaks[k] && run.isNotEmpty) {
        groups.add(_PageGroup(run));
        run = <pw.Widget>[];
      }
      if (k > 0 && !(k < breaks.length && breaks[k])) {
        // فاصله بین اخبار در همان صفحه (متناظر Spacer 0.6cm ویندوز)
        run.add(pw.SizedBox(height: 0.6 * _cm));
      }
      run.addAll(_articleWidgets(articles[k], k + 1, cfg,
          includeImages: includeImages, template: template));
    }
    if (run.isNotEmpty) groups.add(_PageGroup(run));

    for (final extra in extraAfter) {
      groups.add(_PageGroup([extra]));
    }
    return groups;
  }

  List<int> _tocPages = const [];

  /// ساخت پایش‌نامه کامل - متناظر generate_report ویندوز با دو پاس
  Future<Map<String, Object?>> generatePaishnameh({
    required List<DidebanArticlePdf> articles,
    required String outputPath,
    required DidebanPdfConfig config,
    required String reportNumber,
    DateTime? periodStart,
    DateTime? periodEnd,
    required bool includeImages,
    required bool includeToc,
    required bool includeStats,
    required String template,
    required Map<String, int> statusCounts,
  }) async {
    await _ensureFonts();
    _statusCounts = statusCounts;

    final appLogo = await _loadImageFlexible(
        config.appLogoPdf.isEmpty ? "logo_dideban.png" : config.appLogoPdf);
    final rightLogo = await _loadImageFlexible(
        config.logoRight.isEmpty ? "logo_pasdaran.png" : config.logoRight);
    final leftLogo = await _loadImageFlexible(
        config.logoLeft.isEmpty ? "logo_basij.png" : config.logoLeft);
    _headerLogo = await _loadImageFlexible(
        config.appLogoPdf.isEmpty ? "logo_dideban_small.png" : config.appLogoPdf);

    final info = <String, Object?>{
      "report_number": reportNumber,
      "articles_count": articles.length,
      "period_str": _periodStr(periodStart, periodEnd),
    };

    // ----- پاس ۱: تعیین صفحه شروع هر خبر با پروب -----
    final startPages = List<int>.filled(articles.length, 0);
    final breaks = List<bool>.filled(articles.length, false);

    for (int k = 0; k < articles.length; k++) {
      // A: چیدمان تا پایان خبر k-1 (با شکست‌های قطعی‌شده تا اینجا)
      final probeA = await _probe(
        _buildGroups(articles, config,
            info: info,
            appLogo: appLogo,
            rightLogo: rightLogo,
            leftLogo: leftLogo,
            includeImages: includeImages,
            includeToc: includeToc,
            template: template,
            breaks: breaks,
            articleCount: k),
        config,
        reportNumber,
      );
      // B: شبیه‌سازی CondPageBreak(8cm) ویندوز: فاصله ۰٫۶ + ۸ سانتی‌متر
      final groupsB = _buildGroups(articles, config,
          info: info,
          appLogo: appLogo,
          rightLogo: rightLogo,
          leftLogo: leftLogo,
          includeImages: includeImages,
          includeToc: includeToc,
          template: template,
          breaks: breaks,
          articleCount: k);
      _appendBreakProbe(groupsB);
      final probeB = await _probe(groupsB, config, reportNumber);
      final brk = probeB > probeA;
      breaks[k] = brk;
      // صفحه شروع خبر k (متناظر ArticleStartMarker ویندوز)
      startPages[k] = brk ? (probeA + 1) : probeA;
    }
    _tocPages = startPages;

    // ----- صفحه پایان آخرین خبر (برای نشانه «ادامه خبر N» در پابرگ) -----
    final endAll = await _probe(
      _buildGroups(articles, config,
          info: info,
          appLogo: appLogo,
          rightLogo: rightLogo,
          leftLogo: leftLogo,
          includeImages: includeImages,
          includeToc: includeToc,
          template: template,
          breaks: breaks),
      config,
      reportNumber,
    );

    // نگاشت «صفحه → شماره خبر ادامه‌دار» - اگر خبری چند صفحه ادامه یابد،
    // پابرگ آن صفحات «ادامه خبر N» نشان می‌دهد (بخش ۴ مأموریت)
    final contMap = <int, int>{};
    for (int p = 2; p <= endAll; p++) {
      int lastK = -1;
      for (int k = 0; k < articles.length; k++) {
        if (startPages[k] > 0 && startPages[k] <= p) {
          lastK = k;
        } else if (startPages[k] > p) {
          break;
        }
      }
      if (lastK >= 0 && p > startPages[lastK]) {
        contMap[p] = lastK + 1;
      }
    }

    // ----- پاس آمار: بلوک‌های یکپارچه -----
    // ارتفاع واقعی هر بلوک اندازه‌گیری و بر اساس فضای باقی‌مانده صفحه تصمیم
    // گرفته می‌شود؛ در نتیجه جدول‌های آماری هرگز در محل نامناسب شکسته
    // نمی‌شوند و چند ردیف تنها در صفحه جدید نمی‌افتند (بخش ۵ مأموریت)
    final statsEnabled = includeStats && articles.isNotEmpty;
    final statsBuilders =
        statsEnabled ? _statsBlocks(articles) : <List<pw.Widget> Function()>[];
    final blockHeights = <double>[];
    for (final b in statsBuilders) {
      blockHeights.add(await _measureBlockHeight(b, config, reportNumber));
    }
    final statsBreaks = List<bool>.filled(statsBuilders.length, false);
    double remaining = _contentHeight;
    for (int k = 0; k < statsBuilders.length; k++) {
      final h = blockHeights[k];
      if (h > _contentHeight - 0.2) {
        // بلوک بلندتر از یک صفحه کامل: صفحه تازه + شکست داخلی در محل منطقی
        if (k > 0) statsBreaks[k] = true;
        remaining = 0.2;
      } else if (k > 0 && h > remaining) {
        // کل بلوک به صفحه بعد منتقل می‌شود تا نشکند
        statsBreaks[k] = true;
        remaining = _contentHeight - h;
      } else {
        remaining -= h;
      }
    }

    List<_PageGroup> statsGroupsProbe = <_PageGroup>[];
    if (includeStats && articles.isNotEmpty) {
      statsGroupsProbe = _statsGroups(statsBuilders, statsBreaks);
    }
    final finalWidgets = _finalWidgets(config, info, articles, appLogo: appLogo);
    final groupsFinal = <_PageGroup>[
      ..._buildGroups(articles, config,
          info: info,
          appLogo: appLogo,
          rightLogo: rightLogo,
          leftLogo: leftLogo,
          includeImages: includeImages,
          includeToc: includeToc,
          template: template,
          breaks: breaks),
      ...statsGroupsProbe,
      _PageGroup(finalWidgets),
    ];
    final totalPages = await _probe(groupsFinal, config, reportNumber);

    // ----- ساخت نهایی -----
    final doc = pw.Document(
      title: "پایش‌نامه خبری",
      author: "نرم‌افزار دیده‌بان",
      subject: reportNumber,
      creator: AppConstants.appName,
    );

    final realGroups = <_PageGroup>[
      ..._buildGroups(articles, config,
          info: info,
          appLogo: appLogo,
          rightLogo: rightLogo,
          leftLogo: leftLogo,
          includeImages: includeImages,
          includeToc: includeToc,
          template: template,
          breaks: breaks),
      if (includeStats && articles.isNotEmpty)
        ..._statsGroups(statsBuilders, statsBreaks),
      _PageGroup(finalWidgets),
    ];

    for (final g in realGroups) {
      if (g.cover) {
        doc.addPage(_coverPage(info, config,
            appLogo: appLogo, rightLogo: rightLogo, leftLogo: leftLogo));
      } else {
        doc.addPage(
          pw.MultiPage(
            pageFormat: _pageFormat,
            margin: _contentMargin,
            maxPages: 800,
            header: (ctx) => _headerWidget(config),
            footer: (ctx) => _footerWidget(
                config, reportNumber, ctx.pageNumber, totalPages,
                contArticleNum: contMap[ctx.pageNumber]),
            build: (ctx) => [
              for (final w in g.children)
                pw.Directionality(textDirection: pw.TextDirection.rtl, child: w),
            ],
          ),
        );
      }
    }

    final bytes = await doc.save();
    final f = File(outputPath);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes);

    return {
      "ok": true,
      "path": outputPath,
      "pages": totalPages,
      "article_pages": startPages,
      "article_end_page": endAll,
    };
  }

  /// اندازه‌گیری ارتفاع واقعی یک بلوک با جست‌وجوی دودویی (دقت ~۰٫۱۵ سانتی‌متر).
  /// اگر بلوک حتی به‌تنهایی در یک صفحه جا نشود، مقدار بزرگ‌تر از صفحه برمی‌گردد.
  /// ورودی و خروجی برحسب point است؛ جست‌وجوی دودویی برحسب سانتی‌متر انجام می‌شود.
  Future<double> _measureBlockHeight(List<pw.Widget> Function() builder,
      DidebanPdfConfig cfg, String reportNumber) async {
    try {
      final alone = await _probe([_PageGroup(builder())], cfg, reportNumber);
      if (alone > 1) return _contentHeight + 10;
      // جست‌وجوی دودویی برحسب سانتی‌متر (حد بالا = ارتفاع مفید صفحه)
      double loCm = 0.0;
      double hiCm = _contentHeight / _cm;
      while (hiCm - loCm > 0.15) {
        final midCm = (loCm + hiCm) / 2;
        final p = await _probe([
          _PageGroup([
            pw.SizedBox(height: midCm * _cm),
            ...builder(),
          ])
        ], cfg, reportNumber);
        if (p > 1) {
          hiCm = midCm;
        } else {
          loCm = midCm;
        }
      }
      return _contentHeight - loCm * _cm;
    } catch (_) {
      // بلوک با مشکل چیدمان: به‌صورت محافظه‌کارانه چندصفحه‌ای در نظر گرفته
      // می‌شود تا صفحه تازه بگیرد و روند تولید متوقف نشود
      return _contentHeight + 10;
    }
  }

  /// اندازه‌گیری ارتفاع بلوک (نمایش عمومی برای تست واحدها)
  Future<double> debugMeasureBlockHeight(
          List<pw.Widget> Function() builder,
          DidebanPdfConfig cfg,
          String reportNumber) =>
      _measureBlockHeight(builder, cfg, reportNumber);

  /// گروه‌های صفحه بخش آمار بر اساس تصمیم شکست بلوک‌ها
  List<_PageGroup> _statsGroups(
      List<List<pw.Widget> Function()> builders, List<bool> breaks) {
    final groups = <_PageGroup>[];
    List<pw.Widget> run = <pw.Widget>[];
    for (int k = 0; k < builders.length; k++) {
      if (k > 0 && k < breaks.length && breaks[k] && run.isNotEmpty) {
        groups.add(_PageGroup(run));
        run = <pw.Widget>[];
      }
      run.addAll(builders[k]());
    }
    if (run.isNotEmpty) groups.add(_PageGroup(run));
    return groups;
  }

  /// افزودن شبیه‌ساز شکست صفحه به آخرین گروه.
  /// آستانه ۴٫۶ سانتی‌متر (۰٫۶ فاصله + ۴ سانتی‌متر حداقل فضای عنوان خبر):
  /// - مثل CondPageBreak ویندوز عمل می‌کند اما هوشمندتر؛ عنوان خبر هرگز از
  ///   محتوای خودش جدا نمی‌شود و در عین حال فضای سفید بی‌دلیل ایجاد نمی‌شود
  ///   (بخش ۹ مأموریت: استفاده بهینه از ارتفاع صفحه).
  void _appendBreakProbe(List<_PageGroup> groups) {
    if (groups.isNotEmpty) {
      final last = groups.removeLast();
      groups.add(_PageGroup([
        ...last.children,
        pw.SizedBox(height: 0.6 * _cm),
        pw.SizedBox(height: 4.0 * _cm),
      ]));
    } else {
      groups.add(_PageGroup([
        pw.SizedBox(height: 0.6 * _cm),
        pw.SizedBox(height: 8.0 * _cm),
      ]));
    }
  }
}

/// تبدیل مدل‌های پایگاه‌داده به داده PDF (کمکی سطح بالا)
Future<List<DidebanArticlePdf>> prepareArticlesForPdf(
  List<Article> list, {
  bool includeImages = true,
  Map<String, Uint8List> sourceLogos = const {},
}) async {
  final svc = PdfService();
  final out = <DidebanArticlePdf>[];
  for (final a in list) {
    out.add(await svc.prepareArticle(a,
        includeImages: includeImages, sourceLogos: sourceLogos));
  }
  return out;
}
