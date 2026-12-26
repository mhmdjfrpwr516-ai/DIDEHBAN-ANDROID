/// screens/article_form_screen.dart
/// فرم ثبت/ویرایش خبر - متناظر ui/articles/article_form_view.py ویندوز
/// فیلدها: عنوان، خلاصه، متن کامل، منبع (از جدول منابع)، لینک، دسته، محدوده،
/// منطقه، محل، کلیدواژه، تاریخ انتشار شمسی، وضعیت، اهمیت، علامت مهم،
/// یادداشت کارشناس، یادداشت داخلی، تصاویر چندگانه

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/audit_service.dart';
import '../services/entity_service.dart';

class ArticleFormScreen extends StatefulWidget {
  final Article? existing; // null = ثبت جدید
  const ArticleFormScreen({super.key, this.existing});

  @override
  State<ArticleFormScreen> createState() => _ArticleFormScreenState();
}

class _ArticleFormScreenState extends State<ArticleFormScreen> {
  final ArticleService _svc = ArticleService();
  final EntityService _entities = EntityService();
  final AuditService _audit = AuditService();
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _keywordsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _internalCtrl = TextEditingController();

  List<Category> _categories = [];
  List<Source> _sources = [];
  List<Region> _regions = [];
  int? _categoryId;
  int? _sourceId;
  int? _regionId;
  String _status = "draft";
  String _geoScope = "local";
  int _importance = 3;
  bool _isImportant = false;
  DateTime? _publishedAt;
  List<String> _imagePaths = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadLookups();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = e.title;
      _summaryCtrl.text = e.summary ?? "";
      _contentCtrl.text = e.content;
      _urlCtrl.text = e.sourceUrl ?? "";
      _locationCtrl.text = e.locationName ?? "";
      _keywordsCtrl.text = e.keywords ?? "";
      _notesCtrl.text = e.additionalNotes ?? "";
      _internalCtrl.text = e.internalNotes ?? "";
      _categoryId = e.categoryId;
      _sourceId = e.sourceId;
      _regionId = e.regionId;
      _status = e.status;
      _geoScope = e.geoScope ?? "local";
      _importance = e.importance;
      _isImportant = e.isImportant;
      _publishedAt = e.publishedAt;
      _imagePaths = e.imagesList;
    } else {
      _publishedAt = DateTime.now();
    }
  }

  Future<void> _loadLookups() async {
    final cats = await _svc.getCategories();
    final srcs = await _entities.getSources();
    final regs = await _entities.getRegions();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _sources = srcs;
      _regions = regs;
    });
  }

  Future<void> _pickDate() async {
    final j = _publishedAt != null
        ? Jalali.fromDateTime(_publishedAt!)
        : Jalali.fromDateTime(DateTime.now());
    int selY = j.year, selM = j.month, selD = j.day;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text("انتخاب تاریخ انتشار",
              textDirection: TextDirection.rtl),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: selY,
                      decoration: const InputDecoration(
                          labelText: "سال", isDense: true),
                      items: [
                        for (int y = 1395; y <= 1415; y++)
                          DropdownMenuItem(
                              value: y, child: Text(toPersianDigits("$y"))),
                      ],
                      onChanged: (v) => setD(() => selY = v ?? selY),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: selM,
                      decoration: const InputDecoration(
                          labelText: "ماه", isDense: true),
                      items: [
                        for (int m = 1; m <= 12; m++)
                          DropdownMenuItem(
                              value: m,
                              child: Text(_monthName(m),
                                  textDirection: TextDirection.rtl)),
                      ],
                      onChanged: (v) => setD(() => selM = v ?? selM),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: selD,
                      decoration: const InputDecoration(
                          labelText: "روز", isDense: true),
                      items: [
                        for (int d = 1; d <= 31; d++)
                          DropdownMenuItem(
                              value: d, child: Text(toPersianDigits("$d"))),
                      ],
                      onChanged: (v) => setD(() => selD = v ?? selD),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("انصراف"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, "ok"),
              child: const Text("تأیید"),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      try {
        final g = jalaliToGregorian(selY, selM, selD);
        setState(() => _publishedAt = g);
      } catch (_) {}
    }
  }

  String _monthName(int m) {
    const names = [
      "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
      "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند",
    ];
    return names[m - 1];
  }

  /// انتخاب چند تصویر از گالری و ذخیره امن (متناظر چندتصویری ویندوز با |)
  Future<void> _pickImages() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(imageQuality: 85);
      if (picked.isEmpty) return;
      final saved = <String>[];
      for (final p in picked) {
        saved.add(await _svc.saveImage(p.path));
      }
      if (!mounted) return;
      setState(() => _imagePaths.addAll(saved));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("خطا در بارگذاری تصویر: $e",
                  textDirection: TextDirection.rtl)),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final srcName =
          _sourceId != null
              ? _sources.where((s) => s.id == _sourceId).firstOrNull?.name
              : null;
      final article = Article(
        id: widget.existing?.id,
        title: _titleCtrl.text,
        summary: _summaryCtrl.text.isEmpty ? null : _summaryCtrl.text,
        content: _contentCtrl.text,
        sourceName: srcName,
        sourceId: _sourceId,
        sourceUrl: _urlCtrl.text.isEmpty ? null : _urlCtrl.text,
        categoryId: _categoryId,
        regionId: _regionId,
        geoScope: _geoScope,
        locationName: _locationCtrl.text.isEmpty ? null : _locationCtrl.text,
        keywords: _keywordsCtrl.text.isEmpty ? null : _keywordsCtrl.text,
        additionalNotes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
        internalNotes: _internalCtrl.text.isEmpty ? null : _internalCtrl.text,
        status: _status,
        importance: _importance,
        isImportant: _isImportant,
        publishedAt: _publishedAt,
        imagePath: _imagePaths.isEmpty ? null : _imagePaths.join("|"),
      );
      if (widget.existing == null) {
        final newId = await _svc.addArticle(article,
            userId: AppState.instance.currentUser?.id);
        await _audit.log(
            userId: AppState.instance.currentUser?.id,
            username: AppState.instance.currentUser?.username,
            action: "article_create",
            entityType: "article",
            entityId: newId,
            description: article.title);
      } else {
        await _svc.updateArticle(article);
        await _audit.log(
            userId: AppState.instance.currentUser?.id,
            username: AppState.instance.currentUser?.username,
            action: "article_update",
            entityType: "article",
            entityId: widget.existing!.id,
            description: article.title);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("خطا در ذخیره: $e", textDirection: TextDirection.rtl),
          backgroundColor: const Color(AppColors.danger),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? "ثبت خبر جدید" : "ویرایش خبر",
          textDirection: TextDirection.rtl,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saving ? null : _save,
            tooltip: "ذخیره",
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _label("عنوان خبر *"),
            TextFormField(
              controller: _titleCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 2,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "عنوان خبر الزامی است." : null,
            ),
            const SizedBox(height: 10),
            _label("خلاصه خبر"),
            TextFormField(
              controller: _summaryCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 3,
              maxLength: InputLimits.maxSummaryLength,
            ),
            const SizedBox(height: 10),
            _label("متن کامل خبر *"),
            TextFormField(
              controller: _contentCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 10,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "متن خبر الزامی است." : null,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("منبع خبر"),
                      DropdownButtonFormField<int?>(
                        value: _sourceId,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                              value: null,
                              child: Text("بدون منبع",
                                  textDirection: TextDirection.rtl)),
                          ..._sources.map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _sourceId = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("دسته‌بندی"),
                      DropdownButtonFormField<int?>(
                        value: _categoryId,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                              value: null,
                              child: Text("بدون دسته",
                                  textDirection: TextDirection.rtl)),
                          ..._categories.map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _label("لینک خبر (وب‌سایت / کانال)"),
            TextFormField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                  hintText: "https://... یا لینک Telegram / Eitaa / Rubika"),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("محدوده جغرافیایی"),
                      DropdownButtonFormField<String>(
                        value: _geoScope,
                        isExpanded: true,
                        items: geoScopes.entries
                            .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(fontSize: 12)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _geoScope = v ?? "local"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("منطقه"),
                      DropdownButtonFormField<int?>(
                        value: _regionId,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                              value: null,
                              child: Text("بدون منطقه",
                                  textDirection: TextDirection.rtl)),
                          ..._regions.map((r) => DropdownMenuItem(
                                value: r.id,
                                child: Text(r.name,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _regionId = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("نام شهر / محل"),
                      TextFormField(
                        controller: _locationCtrl,
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("کلیدواژه‌ها (با کاما)"),
                      TextFormField(
                        controller: _keywordsCtrl,
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("تاریخ انتشار"),
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(isDense: true),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Icon(Icons.calendar_today,
                                  size: 16, color: Color(AppColors.primary)),
                              Text(
                                jalaliStr(_publishedAt),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                    fontFamily: 'Vazirmatn', fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("وضعیت خبر"),
                      DropdownButtonFormField<String>(
                        value: _status,
                        isExpanded: true,
                        items: articleStatus.entries
                            .where((e) =>
                                AppState.instance.canReview ||
                                e.key == _status ||
                                e.key == "draft" ||
                                e.key == "pending")
                            .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(fontSize: 12)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _status = v ?? "draft"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("سطح اهمیت"),
                      DropdownButtonFormField<int>(
                        value: _importance,
                        isExpanded: true,
                        items: [
                          for (int i = 1; i <= 5; i++)
                            DropdownMenuItem(
                                value: i,
                                child: Text("سطح ${toPersianDigits("$i")}")),
                        ],
                        onChanged: (v) => setState(() => _importance = v ?? 3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("علامت‌گذاری"),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: _isImportant,
                        activeColor: const Color(AppColors.accent),
                        title: Row(
                          children: [
                            Icon(
                              _isImportant ? Icons.star : Icons.star_border,
                              size: 20,
                              color: const Color(AppColors.accent),
                            ),
                            const SizedBox(width: 6),
                            const Text("خبر مهم",
                                style: TextStyle(fontFamily: vazir, fontSize: 13)),
                          ],
                        ),
                        onChanged: (v) => setState(() => _isImportant = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _label("یادداشت کارشناس (نمایش در پایش‌نامه)"),
            TextFormField(
              controller: _notesCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 3,
            ),
            const SizedBox(height: 10),
            _label("یادداشت داخلی (فقط برای همکاران)"),
            TextFormField(
              controller: _internalCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            _label("تصاویر خبر (چندتصویری)"),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    if (_imagePaths.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text("تصویری انتخاب نشده است",
                            style: TextStyle(fontFamily: vazir, fontSize: 12.5)),
                      )
                    else
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _imagePaths.length,
                          itemBuilder: (ctx, i) => Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: File(_imagePaths[i]).existsSync()
                                      ? Image.file(File(_imagePaths[i]),
                                          height: 100,
                                          width: 130,
                                          fit: BoxFit.cover)
                                      : Container(
                                          width: 130,
                                          color: const Color(AppColors.lightGray),
                                          child: const Icon(Icons.broken_image),
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                left: 0,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _imagePaths.removeAt(i)),
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: const BoxDecoration(
                                      color: Color(AppColors.danger),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close,
                                        size: 14,
                                        color: Color(AppColors.white)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickImages,
                            icon: const Icon(Icons.add_photo_alternate_outlined,
                                size: 18),
                            label: const Text("افزودن تصویر از گالری",
                                textDirection: TextDirection.rtl),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _saving
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save),
                          label: const Text(
                            "ذخیره خبر",
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(AppColors.success),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                          label:
                              const Text("انصراف", textDirection: TextDirection.rtl),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(AppColors.mediumGray),
                            side: const BorderSide(color: Color(AppColors.border)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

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
}
