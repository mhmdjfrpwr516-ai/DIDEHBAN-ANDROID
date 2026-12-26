/// screens/report_generator_screen.dart
/// تولید پایش‌نامه - متناظر ui/reports/reports_view.py نسخه ویندوز
/// تنظیمات + قالب گزارش + انتخاب اخبار (صفحه اختصاصی) + تغییر ترتیب +
/// پیش‌نمایش آمار پیش از تولید + کپی از گزارش قبلی + تولید PDF

import '../core/data_bus.dart';
import '../core/guard.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/audit_service.dart';
import '../services/auth_service.dart';
import '../services/entity_service.dart';
import '../services/pdf_service.dart';
import '../services/report_service.dart';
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
  final EntityService _entities = EntityService();
  final AuthService _authSvc = AuthService();
  final AuditService _audit = AuditService();

  final _titleCtrl = TextEditingController(text: "پایش‌نامه خبری");
  final _numberCtrl = TextEditingController();

  List<int> _selectedIds = []; // ترتیب‌دار
  List<Article> _selectedArticles = [];
  DateTime? _periodStart = DateTime.now().subtract(const Duration(days: 7));
  DateTime? _periodEnd = DateTime.now();
  bool _includeImages = true;
  bool _includeToc = true;
  bool _includeStats = true;
  String _template = "standard";
  bool _generating = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    dataRevision.addListener(_onDataChanged);
    _suggestNumber();
    _applyDefaultTitle();
    _consumePendingCopy();
  }

  @override
  void dispose() {
    dataRevision.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (AppState.instance.pendingCopyIds.isNotEmpty) {
      _consumePendingCopy();
    } else if (_selectedIds.isNotEmpty) {
      _refreshSelected();
    }
  }

  /// دریافت اخبار کپی‌شده از گزارش قبلی (از تاریخچه)
  Future<void> _consumePendingCopy() async {
    final ids = AppState.instance.pendingCopyIds;
    if (ids.isEmpty) return;
    AppState.instance.pendingCopyIds = [];
    setState(() => _selectedIds = ids);
    await _refreshSelected();
  }

  Future<void> _applyDefaultTitle() async {
    try {
      final s = await _authSvc.getSettings();
      if (!mounted) return;
      if ((s["report_title"] ?? "").trim().isNotEmpty) {
        setState(() => _titleCtrl.text = s["report_title"]!.trim());
      }
    } catch (_) {}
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
          initialSelected: _selectedIds.toSet(),
          dateFrom: _periodStart,
          dateTo: _periodEnd,
        ),
      ),
    );
    if (result != null) {
      // حفظ ترتیب قبلی برای موارد باقی‌مانده + موارد جدید در انتها
      final kept = _selectedIds.where(result.contains).toList();
      for (final id in result) {
        if (!kept.contains(id)) kept.add(id);
      }
      setState(() => _selectedIds = kept);
      await _refreshSelected();
    }
  }

  /// کپی اخبار از گزارش قبلی - قابلیت جدید مأموریت
  Future<void> _copyFromPrevious() async {
    final history = await _reportSvc.getHistory(limit: 30);
    if (!mounted) return;
    if (history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("هنوز پایش‌نامه‌ای ثبت نشده است.")));
      return;
    }
    final picked = await showDialog<Report>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text("کپی از گزارش قبلی"),
        children: [
          for (final r in history.take(15))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 18, color: Color(AppColors.secondary)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "${r.title} (${toPersianDigits(r.articlesCount.toString())} خبر)",
                      style: const TextStyle(fontFamily: vazir, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final articles = await _reportSvc.getReportArticles(picked.id!);
    setState(() {
      _selectedIds = [for (final a in articles) a.id!];
      _selectedArticles = articles;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "${toPersianDigits(articles.length.toString())} خبر از گزارش «${picked.title}» کپی شد.")));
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
      setState(() {
        _selectedIds = [for (final a in articles) a.id!];
        _selectedArticles = articles;
      });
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
      ids: _selectedIds,
      onlyActive: true,
      limit: 1000,
    );
    // مرتب‌سازی مطابق ترتیب انتخاب
    final map = {for (final a in articles) a.id: a};
    final ordered = [
      for (final id in _selectedIds)
        if (map[id] != null) map[id]!,
    ];
    if (!mounted) return;
    setState(() => _selectedArticles = ordered);
  }

  /// جابه‌جایی ترتیب خبر
  void _moveArticle(int index, int delta) {
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= _selectedArticles.length) return;
    setState(() {
      final a = _selectedArticles.removeAt(index);
      _selectedArticles.insert(newIndex, a);
      final id = _selectedIds.removeAt(index);
      _selectedIds.insert(newIndex, id);
    });
  }

  /// پیش‌نمایش آمار گزارش پیش از تولید - قابلیت مأموریت (۱۵)
  Future<void> _showStatsPreview() async {
    final stats = await _reportSvc.reportStatsPreview(_selectedArticles);
    final cats = stats["categories"] as Map<String, int>;
    final regions = stats["regions"] as Map<String, int>;
    final statuses = stats["statuses"] as Map<String, int>;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("پیش‌نمایش آمار پایش‌نامه",
            textDirection: TextDirection.rtl),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statLine("تعداد کل اخبار", stats["total"]),
              _statLine("اخبار دارای تصویر", stats["images"]),
              const SizedBox(height: 8),
              const Text("تفکیک دسته‌بندی:",
                  style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold, fontSize: 12.5)),
              for (final e in cats.entries)
                _statLine(e.key, e.value),
              const SizedBox(height: 8),
              const Text("تفکیک منطقه:",
                  style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold, fontSize: 12.5)),
              for (final e in regions.entries)
                _statLine(e.key, e.value),
              const SizedBox(height: 8),
              const Text("وضعیت‌ها:",
                  style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold, fontSize: 12.5)),
              for (final e in statuses.entries)
                _statLine(articleStatus[e.key] ?? e.key, e.value),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("بستن")),
        ],
      ),
    );
  }

  Widget _statLine(String label, Object? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(fontFamily: vazir, fontSize: 12.5))),
            Text(
              toPersianDigits(value.toString()),
              style: const TextStyle(
                  fontFamily: vazir,
                  fontWeight: FontWeight.bold,
                  color: Color(AppColors.primary)),
            ),
          ],
        ),
      );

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
    if (!allow(context, AppState.instance.canReport)) return;
    if (_selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text("ابتدا اخبار پایش‌نامه را انتخاب کنید.",
                  textDirection: TextDirection.rtl)));
      return;
    }
    setState(() => _generating = true);
    int? unfinishedId; // رکوردی که هنوز PDF ندارد
    try {
      // ۱. تولید رکورد گزارش
      final result = await _reportSvc.generateReport(
        userId: AppState.instance.currentUser?.id,
        articleIds: _selectedIds,
        reportTitle: _titleCtrl.text.trim(),
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        reportNumber:
            _numberCtrl.text.trim().isEmpty ? null : _numberCtrl.text.trim(),
        includeImages: _includeImages,
        includeToc: _includeToc,
        includeStats: _includeStats,
        template: _template,
        unitName: null,
      );

      unfinishedId = result["report_id"] as int;

      // ۲. آماده‌سازی داده‌ها و تنظیمات PDF
      final articles = result["articles"] as List<Article>;
      final settings = await _authSvc.getSettings();
      final config = DidebanPdfConfig.fromSettings(settings);

      // لوگوهای منابع خبری (متناظر انتقال لوگوها مأموریت)
      final sourceLogos = <String, Uint8List>{};
      final sources = await _entities.getSources();
      for (final s in sources) {
        if (s.logoPath != null) {
          try {
            if (s.logoPath!.startsWith("asset:")) {
              final bd = await DefaultAssetBundle.of(context)
                  .load("assets/images/${s.logoPath!.substring(6)}");
              sourceLogos[s.name] = bd.buffer.asUint8List();
            } else {
              final f = File(s.logoPath!);
              if (await f.exists()) sourceLogos[s.name] = await f.readAsBytes();
            }
          } catch (_) {}
        }
      }

      final prepared = await prepareArticlesForPdf(articles,
          includeImages: _includeImages, sourceLogos: sourceLogos);

      final statusCounts = <String, int>{};
      for (final a in articles) {
        statusCounts[a.status] = (statusCounts[a.status] ?? 0) + 1;
      }

      // ۳. تولید PDF فارسی مطابق طراحی ویندوز
      final exportDir = await DatabaseHelper.instance.exportDir();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final reportId = result["report_id"] as int;
      // نام‌گذاری استاندارد و قابل جست‌وجو: Paishnameh_<شماره گزارش>_<زمان>
      final safeNumber =
          (result["report_number"] as String).replaceAll(RegExp(r'\s+'), '-');
      final path = "$exportDir/Paishnameh_${safeNumber}_$timestamp.pdf";

      final pdfResult = await _pdfSvc.generatePaishnameh(
        articles: prepared,
        outputPath: path,
        config: config,
        reportNumber: result["report_number"] as String,
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        includeImages: _includeImages,
        includeToc: _includeToc,
        includeStats: _includeStats,
        template: _template,
        statusCounts: statusCounts,
      );

      // ۴. ثبت مسیر فایل و شماره صفحات
      await _reportSvc.setPdfPath(reportId, path);
      unfinishedId = null;
      final articlePages = (pdfResult["article_pages"] as List<int>);
      await _reportSvc.saveArticlePageNumbers(
          reportId, [for (final a in articles) a.id!], articlePages);

      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "report_generate",
          entityType: "report",
          entityId: reportId,
          description:
              "${_titleCtrl.text.trim()} (${articles.length} خبر، ${pdfResult["pages"]} صفحه)");

      if (!mounted) return;
      setState(() => _generating = false);
      final share = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("پایش‌نامه تولید شد",
              textDirection: TextDirection.rtl),
          content: Text(
            "پایش‌نامه با ${toPersianDigits(articles.length.toString())} خبر در ${toPersianDigits((pdfResult["pages"] as int).toString())} صفحه تولید شد.\n"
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
              child: const Text("اشتراک‌گذاری فایل",
                  textDirection: TextDirection.rtl),
            ),
          ],
        ),
      );
      if (share == true) {
        await Share.shareXFiles([XFile(path)],
            text: "پایش‌نامه ${_titleCtrl.text.trim()}");
      }
      await _suggestNumber();
    } catch (e) {
      if (unfinishedId != null) await _reportSvc.deleteReport(unfinishedId!);
      if (!mounted) return;
      setState(() => _generating = false);
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("خطا در تولید پایش‌نامه",
              textDirection: TextDirection.rtl),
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
                  TextFormField(
                      controller: _titleCtrl, textDirection: TextDirection.rtl),
                  const SizedBox(height: 10),
                  _label("شماره پایش‌نامه"),
                  TextFormField(
                      controller: _numberCtrl, textDirection: TextDirection.ltr),
                  const SizedBox(height: 10),
                  _label("قالب پایش‌نامه"),
                  DropdownButtonFormField<String>(
                    value: _template,
                    isExpanded: true,
                    items: [
                      for (final e in reportTemplates.entries)
                        DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(fontSize: 12))),
                    ],
                    onChanged: (v) => setState(() => _template = v ?? "standard"),
                  ),
                  const SizedBox(height: 10),
                  _label("بازه زمانی گزارش"),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isFrom: true),
                          child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: "از", isDense: true),
                            child: Text(
                              jalaliStr(_periodStart),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontFamily: 'Vazirmatn', fontSize: 12.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isFrom: false),
                          child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: "تا", isDense: true),
                            child: Text(
                              jalaliStr(_periodEnd),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontFamily: 'Vazirmatn', fontSize: 12.5),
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
                      _chk("فهرست مطالب", _includeToc,
                          (v) => setState(() => _includeToc = v)),
                      _chk("آمار پایانی", _includeStats,
                          (v) => setState(() => _includeStats = v)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // بخش اخبار انتخاب‌شده
          _sectionTitle("اخبار انتخاب‌شده برای پایش‌نامه"),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Text(
                    "روی «انتخاب اخبار» بزنید تا در صفحه اختصاصی، جست‌وجو، فیلتر و انتخاب تکی یا گروهی انجام دهید. ترتیب اخبار را می‌توانید در همین صفحه با فلش‌ها تغییر دهید.",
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
                        style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _quickSelectInRange,
                          icon: const Icon(Icons.date_range, size: 18),
                          label: const Text(
                            "انتخاب سریع بازه",
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _copyFromPrevious,
                          icon: const Icon(Icons.copy_all_outlined, size: 18),
                          label: const Text(
                            "کپی از گزارش قبلی",
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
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
                      if (_selectedIds.isNotEmpty) ...[
                        TextButton.icon(
                          onPressed: _showStatsPreview,
                          icon: const Icon(Icons.bar_chart, size: 16),
                          label: const Text("پیش‌نمایش آمار",
                              style: TextStyle(
                                  fontFamily: vazir, fontSize: 12)),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedIds = [];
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
                    ],
                  ),
                  // لیست ترتیب‌دار اخبار انتخاب‌شده
                  if (_selectedArticles.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    for (int i = 0; i < _selectedArticles.length; i++)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).cardColor
                              : const Color(AppColors.rowAlt),
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(AppColors.primary),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                toPersianDigits((i + 1).toString()),
                                style: const TextStyle(
                                    fontFamily: vazir,
                                    fontSize: 11,
                                    color: Color(AppColors.white),
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(status: _selectedArticles[i].status),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedArticles[i].title,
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
                            Column(
                              children: [
                                InkWell(
                                  onTap: i == 0
                                      ? null
                                      : () => _moveArticle(i, -1),
                                  child: Icon(Icons.arrow_upward,
                                      size: 16,
                                      color: i == 0
                                          ? Theme.of(context).dividerColor
                                          : const Color(AppColors.secondary)),
                                ),
                                InkWell(
                                  onTap: i == _selectedArticles.length - 1
                                      ? null
                                      : () => _moveArticle(i, 1),
                                  child: Icon(Icons.arrow_downward,
                                      size: 16,
                                      color: i == _selectedArticles.length - 1
                                          ? Theme.of(context).dividerColor
                                          : const Color(AppColors.secondary)),
                                ),
                              ],
                            ),
                          ],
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
              ? const Center(
                  child: Column(children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 10),
                  Text("در حال تولید پایش‌نامه…",
                      textDirection: TextDirection.rtl,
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
