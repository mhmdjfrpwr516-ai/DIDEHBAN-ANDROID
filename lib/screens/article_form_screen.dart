/// screens/article_form_screen.dart
/// فرم ثبت/ویرایش خبر - متناظر ui/articles/article_form_dialog.py
/// همه فیلدهای نسخه ویندوز: عنوان، خلاصه، متن، منبع، دسته، محدوده، محل،
/// کلیدواژه، تاریخ انتشار (شمسی)، وضعیت، اهمیت، یادداشت، تصویر

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../models/models.dart';
import '../services/article_service.dart';

class ArticleFormScreen extends StatefulWidget {
  final Article? existing; // null = ثبت جدید
  const ArticleFormScreen({super.key, this.existing});

  @override
  State<ArticleFormScreen> createState() => _ArticleFormScreenState();
}

class _ArticleFormScreenState extends State<ArticleFormScreen> {
  final ArticleService _svc = ArticleService();
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _keywordsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  List<Category> _categories = [];
  int? _categoryId;
  String _status = "draft";
  String _geoScope = "local";
  int _importance = 3;
  DateTime? _publishedAt;
  String? _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = e.title;
      _summaryCtrl.text = e.summary ?? "";
      _contentCtrl.text = e.content;
      _sourceCtrl.text = e.sourceName ?? "";
      _locationCtrl.text = e.locationName ?? "";
      _keywordsCtrl.text = e.keywords ?? "";
      _notesCtrl.text = e.additionalNotes ?? "";
      _categoryId = e.categoryId;
      _status = e.status;
      _geoScope = e.geoScope ?? "local";
      _importance = e.importance;
      _publishedAt = e.publishedAt;
      _imagePath = e.imagePath;
    } else {
      _publishedAt = DateTime.now();
    }
  }

  Future<void> _loadCategories() async {
    final cats = await _svc.getCategories();
    if (!mounted) return;
    setState(() => _categories = cats);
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
          title: const Text("انتخاب تاریخ انتشار", textDirection: TextDirection.rtl),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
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
                  const SizedBox(width: 8),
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: selD,
                      decoration: const InputDecoration(labelText: "روز", isDense: true),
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

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    try {
      final path = await _svc.saveImage(picked.path);
      setState(() => _imagePath = path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("خطا در بارگذاری تصویر: $e", textDirection: TextDirection.rtl)),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final article = Article(
        id: widget.existing?.id,
        title: _titleCtrl.text,
        summary: _summaryCtrl.text.isEmpty ? null : _summaryCtrl.text,
        content: _contentCtrl.text,
        sourceName: _sourceCtrl.text.isEmpty ? null : _sourceCtrl.text,
        categoryId: _categoryId,
        geoScope: _geoScope,
        locationName: _locationCtrl.text.isEmpty ? null : _locationCtrl.text,
        keywords: _keywordsCtrl.text.isEmpty ? null : _keywordsCtrl.text,
        additionalNotes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
        status: _status,
        importance: _importance,
        publishedAt: _publishedAt,
        imagePath: _imagePath,
      );
      if (widget.existing == null) {
        await _svc.addArticle(article, userId: 1);
      } else {
        await _svc.updateArticle(article);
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
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("منبع خبر"),
                      TextFormField(
                        controller: _sourceCtrl,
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
                      _label("دسته‌بندی"),
                      DropdownButtonFormField<int?>(
                        value: _categoryId,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(value: null, child: Text("بدون دسته", textDirection: TextDirection.rtl)),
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
            Row(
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
                      _label("نام شهر / منطقه"),
                      TextFormField(
                        controller: _locationCtrl,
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
                      _label("کلیدواژه‌ها (با کاما)"),
                      TextFormField(
                        controller: _keywordsCtrl,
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
                      _label("تاریخ انتشار"),
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(isDense: true),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Icon(Icons.calendar_today, size: 16, color: Color(AppColors.primary)),
                              Text(
                                jalaliStr(_publishedAt),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                              ),
                            ],
                          ),
                        ),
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
                      _label("وضعیت خبر"),
                      DropdownButtonFormField<String>(
                        value: _status,
                        isExpanded: true,
                        items: articleStatus.entries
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
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label("اهمیت (۱ تا ۵)"),
                      DropdownButtonFormField<int>(
                        value: _importance,
                        isExpanded: true,
                        items: [
                          for (int i = 1; i <= 5; i++)
                            DropdownMenuItem(
                                value: i, child: Text(toPersianDigits("$i"))),
                        ],
                        onChanged: (v) => setState(() => _importance = v ?? 3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _label("یادداشت کارشناس"),
            TextFormField(
              controller: _notesCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            // تصویر خبر
            _label("تصویر خبر"),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    if (_imagePath != null && File(_imagePath!).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_imagePath!),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.image_outlined, size: 18),
                            label: Text(
                              _imagePath == null ? "انتخاب تصویر" : "تغییر تصویر",
                              textDirection: TextDirection.rtl,
                            ),
                          ),
                        ),
                        if (_imagePath != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Color(AppColors.danger)),
                            onPressed: () => setState(() => _imagePath = null),
                          ),
                        ],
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
                            style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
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
                          label: const Text("انصراف", textDirection: TextDirection.rtl),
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
