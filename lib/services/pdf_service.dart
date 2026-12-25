/// services/pdf_service.dart
/// مولد PDF فارسی پایش‌نامه - متناظر reports/pdf_generator.py نسخه ویندوز
/// ساختار: جلد → فهرست مطالب → اخبار (با تصویر) → آمار پایانی
/// تمام متن‌ها راست‌چین با فونت وزیرمتن و ارقام فارسی

import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/constants.dart';
import '../core/jalali.dart';
import '../models/models.dart';

class PdfService {
  pw.Font? _fontRegular;
  pw.Font? _fontBold;
  pw.Font? _fontMedium;

  Future<void> _loadFonts() async {
    if (_fontRegular != null) return;
    final r = await rootBundle.load("assets/fonts/Vazirmatn-Regular.ttf");
    final b = await rootBundle.load("assets/fonts/Vazirmatn-Bold.ttf");
    final m = await rootBundle.load("assets/fonts/Vazirmatn-Medium.ttf");
    _fontRegular = pw.Font.ttf(r);
    _fontBold = pw.Font.ttf(b);
    _fontMedium = pw.Font.ttf(m);
  }

  pw.TextStyle _style({
    double fontSize = 10,
    bool bold = false,
    bool medium = false,
    PdfColor? color,
    double? lineHeight,
  }) {
    return pw.TextStyle(
      font: bold ? _fontBold : (medium ? _fontMedium : _fontRegular),
      fontSize: fontSize,
      color: color ?? const PdfColor.fromInt(AppColors.darkGray),
      lineHeight: lineHeight,
    );
  }

  /// تولید فایل PDF پایش‌نامه - متناظر PaishnamehPDFGenerator.generate_report
  Future<String> generateReport({
    required String outputPath,
    required List<Article> articles,
    required String reportTitle,
    required String reportNumber,
    DateTime? periodStart,
    DateTime? periodEnd,
    bool includeImages = true,
    bool includeToc = true,
    bool includeStats = true,
    String unitName = "واحد پایش اخبار شهرستان خوی",
    String headerText = "سامانه رصد و پایش و اثرسنجی شهرستان خوی",
    String footerText = "نرم‌افزار دیده‌بان",
    String? logoAssetPath,
  }) async {
    await _loadFonts();
    final logo = logoAssetPath != null
        ? await rootBundle.load(logoAssetPath)
        : null;
    final logoImage = logo != null ? pw.MemoryImage(logo.buffer.asUint8List()) : null;

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: _fontRegular!,
        bold: _fontBold,
      ),
    );

    final primary = const PdfColor.fromInt(AppColors.primary);
    final accent = const PdfColor.fromInt(AppColors.accent);
    final borderC = const PdfColor.fromInt(AppColors.border);
    final lightBg = const PdfColor.fromInt(AppColors.lightGray);

    final today = DateTime.now();

    // ---------------------------------------------------------------
    // صفحه جلد - متناظر cover page
    // ---------------------------------------------------------------
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              if (logoImage != null) ...[
                pw.Center(child: pw.Image(logoImage, width: 140, height: 94)),
                pw.SizedBox(height: 24),
              ],
              pw.Text(headerText,
                  style: _style(fontSize: 14, bold: true, color: primary),
                  textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 40),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 20, horizontal: 36),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: primary, width: 2),
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(reportTitle,
                        style: _style(fontSize: 22, bold: true, color: primary),
                        textAlign: pw.TextAlign.center),
                    pw.SizedBox(height: 14),
                    pw.Text("شماره پایش‌نامه: ${toPersianDigits(reportNumber)}",
                        style: _style(fontSize: 13, medium: true),
                        textAlign: pw.TextAlign.center),
                    pw.SizedBox(height: 8),
                    pw.Text(
                        "بازه گزارش: ${jalaliStr(periodStart)} تا ${jalaliStr(periodEnd)}",
                        style: _style(fontSize: 12),
                        textAlign: pw.TextAlign.center),
                  ],
                ),
              ),
              pw.SizedBox(height: 40),
              pw.Text("$unitName - ${AppConstants.appOrganization}",
                  style: _style(fontSize: 12, color: primary),
                  textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 6),
              pw.Text("تاریخ تهیه: ${jalaliStrLong(today)}",
                  style: _style(fontSize: 12),
                  textAlign: pw.TextAlign.center),
              pw.SizedBox(height: 6),
              pw.Text("تعداد اخبار: ${toPersianDigits(articles.length.toString())} مورد",
                  style: _style(fontSize: 12),
                  textAlign: pw.TextAlign.center),
            ],
          ),
        ),
      ),
    );

    // ---------------------------------------------------------------
    // فهرست مطالب - متناظر TOC
    // ---------------------------------------------------------------
    if (includeToc && articles.isNotEmpty) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text("فهرست مطالب",
                    style: _style(fontSize: 16, bold: true, color: primary)),
                pw.SizedBox(height: 12),
                pw.Container(
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderC),
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  padding: const pw.EdgeInsets.all(12),
                  child: pw.Column(
                    children: [
                      for (int i = 0; i < articles.length; i++)
                        pw.Container(
                          margin: const pw.EdgeInsets.only(bottom: 6),
                          child: pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Container(
                                width: 22,
                                alignment: pw.Alignment.center,
                                child: pw.Text(
                                  "${toPersianDigits((i + 1).toString())}.",
                                  style: _style(fontSize: 10, bold: true, color: accent),
                                ),
                              ),
                              pw.SizedBox(width: 6),
                              pw.Expanded(
                                child: pw.Text(articles[i].title,
                                    style: _style(fontSize: 10, medium: true)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ---------------------------------------------------------------
    // صفحات اخبار - متناظر article sections
    // ---------------------------------------------------------------
    for (int i = 0; i < articles.length; i++) {
      final a = articles[i];
      final pw.MemoryImage? img = (includeImages &&
              a.imagePath != null &&
              a.imagePath!.isNotEmpty &&
              File(a.imagePath!).existsSync())
          ? pw.MemoryImage(File(a.imagePath!).readAsBytesSync())
          : null;

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(40, 56, 40, 48),
          header: (ctx) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                if (logoImage != null) pw.Image(logoImage, width: 52, height: 35),
                pw.Text(reportTitle,
                    style: _style(fontSize: 9, color: primary)),
                pw.Text("صفحه ${toPersianDigits((ctx.pageNumber + 1).toString())}",
                    style: _style(fontSize: 9, color: const PdfColor.fromInt(AppColors.mediumGray))),
              ],
            ),
          ),
          footer: (ctx) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(children: [
              pw.Container(height: 1, color: borderC),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(footerText,
                      style: _style(fontSize: 8, color: const PdfColor.fromInt(AppColors.mediumGray))),
                  pw.Text("شماره: ${toPersianDigits(reportNumber)}",
                      style: _style(fontSize: 8, color: const PdfColor.fromInt(AppColors.mediumGray))),
                ],
              ),
            ]),
          ),
          build: (ctx) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // شماره خبر
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: pw.BoxDecoration(
                    color: primary,
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Text(
                    "خبر شماره ${toPersianDigits((i + 1).toString())}",
                    style: _style(fontSize: 11, bold: true, color: const PdfColor.fromInt(AppColors.white)),
                  ),
                ),
                pw.SizedBox(height: 10),
                // عنوان
                pw.Text(a.title,
                    style: _style(fontSize: 14, bold: true, color: primary)),
                pw.SizedBox(height: 8),
                // جدول مشخصات - متناظر جدول متادیتا
                pw.Container(
                  decoration: pw.BoxDecoration(
                    color: lightBg,
                    border: pw.Border.all(color: borderC),
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  padding: const pw.EdgeInsets.all(10),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                          "منبع: ${a.sourceName ?? '-'}   |   دسته‌بندی: ${a.categoryName ?? '-'}",
                          style: _style(fontSize: 9.5)),
                      pw.SizedBox(height: 4),
                      pw.Text(
                          "تاریخ انتشار: ${jalaliStr(a.publishedAt)}   |   محدوده: ${geoScopes[a.geoScope] ?? a.geoScope ?? '-'}",
                          style: _style(fontSize: 9.5)),
                      if (a.locationName != null && a.locationName!.isNotEmpty) ...[
                        pw.SizedBox(height: 4),
                        pw.Text("محل: ${a.locationName!}", style: _style(fontSize: 9.5)),
                      ],
                      if (a.keywords != null && a.keywords!.isNotEmpty) ...[
                        pw.SizedBox(height: 4),
                        pw.Text("کلیدواژه‌ها: ${a.keywords!}", style: _style(fontSize: 9.5)),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),
                // خلاصه - متناظر summary box
                if (a.summary != null && a.summary!.trim().isNotEmpty) ...[
                  pw.Text("خلاصه خبر", style: _style(fontSize: 11, bold: true, color: accent)),
                  pw.SizedBox(height: 4),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(color: accent, width: 3),
                      ),
                    ),
                    child: pw.Text(a.summary!,
                        style: _style(fontSize: 10), textAlign: pw.TextAlign.justify),
                  ),
                  pw.SizedBox(height: 10),
                ],
                // تصویر - متناظر include_images
                if (img != null) ...[
                  pw.Center(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(4),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: borderC),
                        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Image(img, width: 300, height: 200, fit: pw.BoxFit.cover),
                    ),
                  ),
                  pw.SizedBox(height: 10),
                ],
                // متن کامل
                pw.Text("متن خبر", style: _style(fontSize: 11, bold: true, color: accent)),
                pw.SizedBox(height: 4),
                pw.Text(a.content,
                    style: _style(fontSize: 10.5, lineHeight: 1.8),
                    textAlign: pw.TextAlign.justify),
                // یادداشت تکمیلی
                if (a.additionalNotes != null && a.additionalNotes!.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Text("یادداشت کارشناس", style: _style(fontSize: 11, bold: true, color: accent)),
                  pw.SizedBox(height: 4),
                  pw.Text(a.additionalNotes!, style: _style(fontSize: 10)),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // ---------------------------------------------------------------
    // صفحه آمار پایانی - متناظر include_stats
    // ---------------------------------------------------------------
    if (includeStats && articles.isNotEmpty) {
      // آمار از روی اخبار این گزارش
      final byCat = <String, int>{};
      final byScope = <String, int>{};
      for (final a in articles) {
        final cat = a.categoryName ?? "بدون دسته";
        byCat[cat] = (byCat[cat] ?? 0) + 1;
        final sc = geoScopes[a.geoScope] ?? a.geoScope ?? "نامشخص";
        byScope[sc] = (byScope[sc] ?? 0) + 1;
      }

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text("آمار پایانی پایش‌نامه",
                    style: _style(fontSize: 16, bold: true, color: primary)),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: lightBg,
                    border: pw.Border.all(color: borderC),
                    borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Column(children: [
                    pw.Text("تعداد کل اخبار این پایش‌نامه: ${toPersianDigits(articles.length.toString())}",
                        style: _style(fontSize: 12, bold: true)),
                  ]),
                ),
                pw.SizedBox(height: 14),
                pw.Text("تفکیک بر اساس دسته‌بندی",
                    style: _style(fontSize: 12, bold: true, color: accent)),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: borderC),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColor(0.08, 0.18, 0.31)),
                      children: [
                        _cell("دسته‌بندی", header: true),
                        _cell("تعداد", header: true),
                        _cell("درصد", header: true),
                      ],
                    ),
                    for (final e in byCat.entries)
                      pw.TableRow(children: [
                        _cell(e.key),
                        _cell(toPersianDigits(e.value.toString())),
                        _cell(toPersianDigits(
                            "${(e.value * 100 / articles.length).toStringAsFixed(1)}%")),
                      ]),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.Text("تفکیک بر اساس محدوده جغرافیایی",
                    style: _style(fontSize: 12, bold: true, color: accent)),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: borderC),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColor(0.08, 0.18, 0.31)),
                      children: [
                        _cell("محدوده", header: true),
                        _cell("تعداد", header: true),
                        _cell("درصد", header: true),
                      ],
                    ),
                    for (final e in byScope.entries)
                      pw.TableRow(children: [
                        _cell(e.key),
                        _cell(toPersianDigits(e.value.toString())),
                        _cell(toPersianDigits(
                            "${(e.value * 100 / articles.length).toStringAsFixed(1)}%")),
                      ]),
                  ],
                ),
                pw.SizedBox(height: 30),
                pw.Text("تاریخ تولید: ${jalaliStrLong(today)}",
                    style: _style(fontSize: 10)),
                pw.SizedBox(height: 4),
                pw.Text(unitName, style: _style(fontSize: 10, color: primary)),
              ],
            ),
          ),
        ),
      );
    }

    final file = File(outputPath);
    await file.writeAsBytes(await doc.save());
    return outputPath;
  }

  pw.Widget _cell(String text, {bool header = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: _style(
          fontSize: 9.5,
          bold: header,
          color: header ? const PdfColor.fromInt(AppColors.white) : null,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }
}
