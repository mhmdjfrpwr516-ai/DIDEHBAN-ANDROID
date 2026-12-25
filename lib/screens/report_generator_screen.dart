/// screens/report_generator_screen.dart
/// تولید پایش‌نامه - متناظر ui/reports/reports_view.py نسخه ویندوز (تب جدید)
/// تنظیمات + لیست خلاصه انتخاب‌شده‌ها + دکمه «انتخاب اخبار» (صفحه اختصاصی) + تولید PDF

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/constants.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/report_service.dart';
import '../services/pdf_service.dart';
import 'article_selector_screen.dart';
import 'report_history_screen.dart';

class ReportGeneratorScreen extends StatefulWidget {
  const ReportGeneratorScreen({super.key});

  @override
  State<ReportGeneratorScreen> createState() => _ReportGeneratorScreenState();
}

class _ReportGeneratorScreenState extends State<ReportGeneratorScreen>
    with AutomaticKeepAliveClientMixin {
  final ArticleService _articleSvc = ArticleService();
  final ReportService _reportSvc = ReportService();
  final PdfService _pdfSvc = PdfService();

  final _titleCtrl = TextEditingController(text: "پایش‌نامه خبری");
  final _numberCtrl = TextEditingController();

  Set<int> _selectedIds = {};
  List<Article> _selectedArticles = [];
  DateTime? _periodStart = DateTime.now().subtract(const Duration(days: 7));
  DateTime? _periodEnd = DateTime.now();
  bool _includeImages = true;
  bool _includeToc = true;
  bool _includeStats = true;
  bool _generating = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // پیش‌نهاد شماره گزارش
    _suggestNumber();
  }

  Future<void> _suggestNumber() async {
    try {
      final n = await _reportSvc.generateReportNumber(DateTime.now());
      if (!mounted) return;
      setState(() => _numberCtrl.text = n);
    } catch (_) {}
  }

  Future<void> _openSelector() async {
    final result = await Navigator.of(context).push<Set<int>>(
      MaterialPageRoute(
        builder: (_) => ArticleSelectorScreen(
          initialSelected: _selectedIds,
          dateFrom: _periodStart,
          dateTo: _periodEnd,
        ),
      ),
    );
    if (result != null) {
      setState(() => _selectedIds = result);
      await _refreshSelected();
    }
  }

  /// انتخاب سریع اخبار تأییدشده در بازه - متناظر _quick_select_in_range
  Future<void> _quickSelectInRange() async {
    try {
      final articles = await _reportSvc.previewArticlesByDate(
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        onlyApproved: true,
      );
      setState(() => _selectedIds = {for (final a in articles) if (a.id != null) a.id!});
      await _refreshSelected();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${toPersianDigits(_selectedIds.length.toString())} خبر تأییدشده در بازه ${jalaliStr(_periodStart)} تا ${jalaliStr(_periodEnd)} انتخاب شد.",
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("خطا: $e", textDirection: TextDirection.rtl),
            backgroundColor: const Color(AppColors.danger),
          ),
        );
      }
    }
  }

  Future<void> _refreshSelected() async {
    if (_selectedIds.isEmpty) {
      setState(() => _selectedArticles = []);
      return;
    }
    final articles = await _articleSvc.searchArticles(
      ids: _selectedIds.toList(),
      onlyActive: true,
      limit: 1000,
    );
    if (!mounted) return;
    setState(() => _selectedArticles = articles);
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final base = isFrom ? _periodStart : _periodEnd;
    final j = base != null ? Jalali.fromDateTime(base) : todayJalali();
    int selY = j.year, selM = j.month, selD = j.day;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(isFrom ? "بازه: از تاریخ" : "بازه: تا تاریخ",
              textDirection: TextDirection.rtl),
          content: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: selY,
                  decoration: const InputDecoration(labelText: "سال", isDense: true),
                  items: [
                    for (int y = 1395; y <= 1415; y++)
                      DropdownMenuItem(value: y, child: Text(toPersianDigits("$y"))),
                  ],
                  onChanged: (v) => setD(() => selY = v ?? selY),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: selM,
                  decoration: const InputDecoration(labelText: "ماه", isDense: true),
                  items: [
                    for (int m = 1; m <= 12; m++)
                      DropdownMenuItem(
                          value: m,
                          child: Text(_monthName(m), textDirection: TextDirection.rtl)),
                  ],
                  onChanged: (v) => setD(() => selM = v ?? selM),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: selD,
                  decoration: const InputDecoration(labelText: "روز", isDense: true),
                  items: [
                    for (int d = 1; d <= 31; d++)
                      DropdownMenuItem(value: d, child: Text(toPersianDigits("$d"))),
                  ],
                  onChanged: (v) => setD(() => selD = v ?? selD),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("تأیید"),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        final g = jalaliToGregorian(selY, selM, selD);
        setState(() => isFrom ? _periodStart = g : _periodEnd = g);
      } catch (_) {}
    }
  }

  /// تولید پایش‌نامه - متناظر _generate_report نسخه ویندوز
  Future<void> _generate() async {
    setState(() => _generating = true);
    try {
      // ۱. تولید رکورد گزارش
      final result = await _reportSvc.generateReport(
        userId: 1,
        articleIds: _selectedIds.toList(),
        reportTitle: _titleCtrl.text.trim(),
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        reportNumber: _numberCtrl.text.trim().isEmpty ? null : _numberCtrl.text.trim(),
        includeImages: _includeImages,
        includeToc: _includeToc,
        includeStats: _includeStats,
      );

      // ۲. تولید PDF فارسی
      final exportDir = await DatabaseHelper.instance.exportDir();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final reportId = result["report_id"] as int;
      final path = "$exportDir/paishname_${reportId}_$timestamp.pdf";
      final articles = result["articles"] as List<Article>;

      await _pdfSvc.generateReport(
        outputPath: path,
        articles: articles,
        reportTitle: _titleCtrl.text.trim(),
        reportNumber: result["report_number"] as String,
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        includeImages: _includeImages,
        includeToc: _includeToc,
        includeStats: _includeStats,
        logoAssetPath: "assets/images/logo_dideban.png",
      );

      // ۳. ثبت مسیر فایل
      await _reportSvc.setPdfPath(reportId, path);

      if (!mounted) return;
      setState(() => _generating = false);
      // تأیید و پیشنهاد اشتراک‌گذاری - متناظر پیام موفقیت ویندوز
      final share = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("پایش‌نامه تولید شد", textDirection: TextDirection.rtl),
          content: Text(
            "پایش‌نامه با ${toPersianDigits(articles.length.toString())} خبر تولید شد.\n"
            "شماره: ${toPersianDigits(result["report_number"] as String)}\n"
            "مسیر ذخیره: پوشه exports برنامه",
            textDirection: TextDirection.rtl,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("بعداً", textDirection: TextDirection.rtl),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("اشتراک‌گذاری فایل", textDirection: TextDirection.rtl),
            ),
          ],
        ),
      );
      if (share == true) {
        await Share.shareXFiles([XFile(path)],
            text: "پایش‌نامه ${_titleCtrl.text.trim()}");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("خطا در تولید پایش‌نامه", textDirection: TextDirection.rtl),
          content: Text("$e", textDirection: TextDirection.rtl),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("بستن"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ReportHistoryScreen()),
          );
        },
        backgroundColor: const Color(AppColors.secondary),
        foregroundColor: const Color(AppColors.white),
        icon: const Icon(Icons.history),
        label: const Text("تاریخچه", style: TextStyle(fontFamily: 'Vazirmatn')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // بخش تنظیمات - متناظر settings_group
          _sectionTitle("تنظیمات پایش‌نامه"),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _label("عنوان پایش‌نامه"),
                  TextFormField(controller: _titleCtrl, textDirection: TextDirection.rtl),
                  const SizedBox(height: 10),
                  _label("شماره پایش‌نامه"),
                  TextFormField(controller: _numberCtrl, textDirection: TextDirection.ltr),
                  const SizedBox(height: 10),
                  _label("بازه زمانی گزارش"),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isFrom: true),
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: "از", isDense: true),
                            child: Text(
                              jalaliStr(_periodStart),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isFrom: false),
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: "تا", isDense: true),
                            child: Text(
                              jalaliStr(_periodEnd),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // گزینه‌های محتوا - متناظر content_row
                  _label("محتوای گزارش"),
                  Row(
                    children: [
                      _chk("درج تصاویر", _includeImages,
                          (v) => setState(() => _includeImages = v)),
                      _chk("فهرست مطالب", _includeToc, (v) => setState(() => _includeToc = v)),
                      _chk("آمار پایانی", _includeStats,
                          (v) => setState(() => _includeStats = v)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // بخش اخبار انتخاب‌شده - متناظر articles_group (نسخه ساده‌شده با صفحه اختصاصی)
          _sectionTitle("اخبار انتخاب‌شده برای پایش‌نامه"),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Text(
                    "برای انتخاب اخبار موردنظر، روی دکمه «انتخاب اخبار» بزنید. در صفحه بازشده می‌توانید جست‌وجو، فیلتر و انتخاب تکی یا گروهی انجام دهید.",
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(AppColors.mediumGray),
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openSelector,
                      icon: const Icon(Icons.checklist),
                      label: const Text(
                        "انتخاب اخبار",
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _quickSelectInRange,
                    icon: const Icon(Icons.date_range, size: 18),
                    label: const Text(
                      "انتخاب سریع تأییدشده‌های بازه تاریخ",
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // شمارنده - متناظر selected_count
                  Row(
                    children: [
                      Text(
                        "${toPersianDigits(_selectedIds.length.toString())} خبر انتخاب شده",
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(AppColors.primary),
                        ),
                      ),
                      const Spacer(),
                      if (_selectedIds.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedIds.clear();
                              _selectedArticles = [];
                            });
                          },
                          child: const Text(
                            "پاک‌کردن انتخاب",
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              color: Color(AppColors.danger),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // لیست خلاصه اخبار انتخاب‌شده
                  if (_selectedArticles.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    ..._selectedArticles.take(20).map((a) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(AppColors.rowAlt),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(AppColors.border)),
                          ),
                          child: Row(
                            children: [
                              StatusBadge(status: a.status),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  a.title,
                                  textDirection: TextDirection.rtl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    color: Color(AppColors.darkGray),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                    if (_selectedArticles.length > 20)
                      Text(
                        "و ${toPersianDigits((_selectedArticles.length - 20).toString())} خبر دیگر…",
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(AppColors.mediumGray),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // دکمه تولید - متناظر generate_btn
          _generating
              ? const Center(child: Column(children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 10),
                  Text("در حال تولید پایش‌نامه…", textDirection: TextDirection.rtl,
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
                ]))
              : SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _generate,
                    icon: const Icon(Icons.picture_as_pdf, size: 22),
                    label: const Text(
                      "تولید پایش‌نامه PDF",
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(AppColors.accent),
                      foregroundColor: const Color(AppColors.white),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
          const SizedBox(height: 8),
          const Text(
            "PDF فقط از اخبار تأییدشده در بازه تاریخ تولید می‌شود. فایل در پوشه exports برنامه ذخیره می‌شود.",
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 10.5,
              color: Color(AppColors.mediumGray),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _chk(String label, bool value, Function(bool) onChanged) {
    return Expanded(
      child: CheckboxListTile(
        value: value,
        onChanged: (v) => onChanged(v == true),
        title: Text(
          label,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5),
        ),
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: const Color(AppColors.primary),
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(AppColors.primary),
          ),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(AppColors.darkGray),
          ),
        ),
      );

  String _monthName(int m) {
    const names = [
      "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
      "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند",
    ];
    return names[m - 1];
  }
}
