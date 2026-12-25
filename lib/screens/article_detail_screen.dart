/// screens/article_detail_screen.dart
/// جزئیات خبر - متناظر ui/articles/article_detail_dialog.py + ui/review/review_view.py
/// شامل دکمه‌های ویرایش، حذف و بررسی (تأیید/رد) - متناظر جریان بررسی نسخه ویندوز

import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import 'article_form_screen.dart';

class ArticleDetailScreen extends StatefulWidget {
  final int articleId;
  const ArticleDetailScreen({super.key, required this.articleId});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final ArticleService _svc = ArticleService();
  Article? _article;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await _svc.getById(widget.articleId);
    if (!mounted) return;
    setState(() {
      _article = a;
      _loading = false;
    });
  }

  Future<void> _setStatus(String status) async {
    await _svc.setStatus(_article!.id!, status);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "وضعیت خبر به «${articleStatus[status]}» تغییر یافت.",
            textDirection: TextDirection.rtl,
          ),
        ),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف خبر", textDirection: TextDirection.rtl),
        content: Text(
          "آیا از حذف این خبر مطمئن هستید؟ این عملیات خبر را از تمام فهرست‌ها حذف می‌کند.",
          textDirection: TextDirection.rtl,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("انصراف"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppColors.danger),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("حذف"),
          ),
        ],
      ),
    );
    if (confirmed == true && _article != null) {
      await _svc.deleteArticle(_article!.id!);
      if (mounted) Navigator.pop(context, true);
    }
  }

  Future<void> _rejectDialog() async {
    final commentCtrl = TextEditingController();
    final comment = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("رد خبر", textDirection: TextDirection.rtl),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("دلیل رد خبر را وارد کنید (اختیاری):",
                textDirection: TextDirection.rtl),
            const SizedBox(height: 10),
            TextField(
              controller: commentCtrl,
              textDirection: TextDirection.rtl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: "دلیل رد…"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("انصراف"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppColors.danger),
            ),
            onPressed: () => Navigator.pop(ctx, commentCtrl.text),
            child: const Text("رد خبر"),
          ),
        ],
      ),
    );
    if (comment != null) {
      await _svc.setStatus(_article!.id!, "rejected", comment: comment);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_article == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("جزئیات خبر")),
        body: const Center(
          child: Text("خبر یافت نشد", textDirection: TextDirection.rtl),
        ),
      );
    }
    final a = _article!;
    return Scaffold(
      appBar: AppBar(
        title: const Text("جزئیات خبر", textDirection: TextDirection.rtl),
        actions: [
          // ویرایش
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: "ویرایش",
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => ArticleFormScreen(existing: a)),
              );
              _load();
            },
          ),
          // حذف
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: "حذف",
            onPressed: _delete,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: StatusBadge(status: a.status),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // عنوان
          Text(
            a.title,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(AppColors.primary),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          // مشخصات - متناظر جدول مشخصات ویندوز
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _metaRow("منبع", a.sourceName ?? "-", Icons.source_outlined),
                  _metaRow("دسته‌بندی", a.categoryName ?? "-", Icons.category_outlined),
                  _metaRow(
                      "محدوده", geoScopes[a.geoScope] ?? a.geoScope ?? "-", Icons.public),
                  _metaRow("محل", a.locationName ?? "-", Icons.location_on_outlined),
                  _metaRow("تاریخ انتشار", jalaliStr(a.publishedAt), Icons.calendar_today),
                  _metaRow("تاریخ ثبت", jalaliStr(a.registeredAt), Icons.schedule),
                  _metaRow("اهمیت", toPersianDigits("${a.importance}") + " از ۵", Icons.priority_high),
                ],
              ),
            ),
          ),
          // کلیدواژه‌ها - متناظر نمایش برچسب‌ها
          if (a.keywordsList.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              textDirection: TextDirection.rtl,
              children: a.keywordsList
                  .map((k) => Chip(
                        label: Text(k,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: const Color(AppColors.rowAlt),
                      ))
                  .toList(),
            ),
          ],
          // تصویر
          if (a.imagePath != null &&
              a.imagePath!.isNotEmpty &&
              File(a.imagePath!).existsSync()) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(a.imagePath!),
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          ],
          // خلاصه
          if (a.summary != null && a.summary!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionTitle("خلاصه خبر"),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(AppColors.white),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(AppColors.border)),
              ),
              child: Text(
                a.summary!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                    fontFamily: 'Vazirmatn', fontSize: 13, height: 1.8),
              ),
            ),
          ],
          // متن کامل
          const SizedBox(height: 14),
          _sectionTitle("متن کامل خبر"),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(AppColors.white),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(AppColors.border)),
            ),
            child: Text(
              a.content,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'Vazirmatn', fontSize: 13.5, height: 1.9),
            ),
          ),
          // یادداشت کارشناس
          if (a.additionalNotes != null && a.additionalNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionTitle("یادداشت کارشناس"),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(AppColors.warning).withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(AppColors.warning).withOpacity(0.5)),
              ),
              child: Text(
                a.additionalNotes!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                    fontFamily: 'Vazirmatn', fontSize: 13, height: 1.8),
              ),
            ),
          ],
          // نظر بررسی
          if (a.reviewComment != null && a.reviewComment!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _sectionTitle("نظر کارشناس بررسی"),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(AppColors.info).withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(AppColors.info).withOpacity(0.5)),
              ),
              child: Text(
                a.reviewComment!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, height: 1.8),
              ),
            ),
          ],
          const SizedBox(height: 16),
          // دکمه‌های بررسی - متناظر ماژول بررسی و تأیید نسخه ویندوز
          _sectionTitle("بررسی خبر"),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _setStatus("approved"),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text("تأیید خبر", textDirection: TextDirection.rtl),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(AppColors.success),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _rejectDialog,
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text("رد خبر", textDirection: TextDirection.rtl),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(AppColors.danger),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _setStatus("pending"),
                  icon: const Icon(Icons.hourglass_top),
                  label: const Text("در انتظار", textDirection: TextDirection.rtl),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(AppColors.accent),
                    side: const BorderSide(color: Color(AppColors.accent)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Color(AppColors.accent),
          ),
        ),
      );

  Widget _metaRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: const Color(AppColors.mediumGray)),
          const SizedBox(width: 6),
          Text(
            "$label:",
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Color(AppColors.mediumGray),
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(AppColors.darkGray),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
