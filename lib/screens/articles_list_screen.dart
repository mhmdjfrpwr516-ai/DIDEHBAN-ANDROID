/// screens/articles_list_screen.dart
/// لیست اخبار با فیلتر - متناظر ui/articles/articles_view.py
/// جست‌وجو + فیلتر دسته/وضعیت + کارت خبر با نشان وضعیت + FAB ثبت خبر

import '../core/app_state.dart';
import '../core/data_bus.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import 'article_form_screen.dart';
import 'article_detail_screen.dart';

class ArticlesListScreen extends StatefulWidget {
  const ArticlesListScreen({super.key});

  @override
  State<ArticlesListScreen> createState() => ArticlesListScreenState();
}

class ArticlesListScreenState extends State<ArticlesListScreen>
    with AutomaticKeepAliveClientMixin {
  final ArticleService _svc = ArticleService();
  final _searchCtrl = TextEditingController();

  List<Article> _articles = [];
  List<Category> _categories = [];
  String? _filterCategory; // int? در عمل
  int? _filterCategoryId;
  String? _filterStatus;
  bool _onlyImportant = false;
  bool _loading = false;
  Timer? _debounce;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    dataRevision.addListener(_load);
    _searchCtrl.addListener(_onSearchChanged);
    _load();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _load());
  }

  /// بارگذاری مجدد (از صفحات دیگر هم صدا زده می‌شود)
  Future<void> reload() => _load();

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final articles = await _svc.searchArticles(
        keyword: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        categoryId: _filterCategoryId,
        status: _filterStatus,
        onlyImportant: _onlyImportant ? true : null,
        onlyActive: true,
        limit: 500,
      );
      final cats = await _svc.getCategories();
      if (!mounted) return;
      setState(() {
        _articles = articles;
        _categories = cats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    dataRevision.removeListener(_load);
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(body: Column(
      children: [
        // نوار جست‌وجو و فیلترها
        Container(
          color: Theme.of(context).cardColor,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  hintText: "جست‌وجو در عنوان، متن، منبع یا کلیدواژه‌ها…",
                  prefixIcon: const Icon(Icons.search,
                      color: Color(AppColors.mediumGray)),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // فیلتر فقط اخبار مهم
                  FilterChip(
                    label: const Text("فقط مهم",
                        style: TextStyle(fontFamily: vazir, fontSize: 12)),
                    selected: _onlyImportant,
                    onSelected: (v) {
                      setState(() => _onlyImportant = v);
                      _load();
                    },
                    avatar: const Icon(Icons.star,
                        size: 15, color: Color(AppColors.accent)),
                  ),
                  const SizedBox(width: 8),
                  // فیلتر دسته‌بندی
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _categories.any((c) => c.name == _filterCategory)
                          ? _filterCategory
                          : null,
                      isDense: true,
                      decoration:
                          const InputDecoration(labelText: "دسته‌بندی", isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("همه", textDirection: TextDirection.rtl)),
                        ..._categories.map((c) => DropdownMenuItem(
                              value: c.name,
                              child: Text(c.name,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontSize: 12)),
                            )),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _filterCategory = v;
                          _filterCategoryId =
                              v == null ? null : _categories.firstWhere((c) => c.name == v).id;
                        });
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  // فیلتر وضعیت
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _filterStatus,
                      isDense: true,
                      decoration:
                          const InputDecoration(labelText: "وضعیت", isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("همه", textDirection: TextDirection.rtl)),
                        ...articleStatus.entries.map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontSize: 12)),
                            )),
                      ],
                      onChanged: (v) {
                        setState(() => _filterStatus = v);
                        _load();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // تعداد نتایج
        Container(
          color: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).cardColor
              : const Color(AppColors.rowAlt),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Text(
                "${toPersianDigits(_articles.length.toString())} خبر",
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(AppColors.primary),
                ),
              ),
            ],
          ),
        ),
        // لیست اخبار
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _articles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.article_outlined,
                              size: 54, color: Colors.grey.shade400),
                          const SizedBox(height: 10),
                          const Text(
                            "هیچ خبری یافت نشد",
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Color(AppColors.mediumGray),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _articles.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) => _articleCard(_articles[i]),
                      ),
                    ),
        ),
      ],
      ),
      // دکمه ثبت خبر جدید
      floatingActionButton: !AppState.instance.canEditArticles
          ? null
          : FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ArticleFormScreen()),
          );
          _load();
        },
        backgroundColor: const Color(AppColors.accent),
        foregroundColor: const Color(AppColors.white),
        icon: const Icon(Icons.add),
        label: const Text(
          "ثبت خبر",
          style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _articleCard(Article a) {
    final firstImg = a.imagesList.isNotEmpty ? a.imagesList.first : null;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => ArticleDetailScreen(articleId: a.id!)),
          );
          _load();
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (firstImg != null && File(firstImg).existsSync()) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(firstImg),
                          width: 62, height: 62, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      a.title,
                      textDirection: TextDirection.rtl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(AppColors.primary),
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      StatusBadge(status: a.status),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () async {
                          await _svc.toggleImportant(a.id!, !a.isImportant);
                          _load();
                        },
                        child: Icon(
                          a.isImportant ? Icons.star : Icons.star_border,
                          size: 22,
                          color: a.isImportant
                              ? const Color(AppColors.accent)
                              : const Color(AppColors.mediumGray),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.source_outlined,
                      size: 14, color: const Color(AppColors.mediumGray)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      a.sourceName ?? "-",
                      textDirection: TextDirection.rtl,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(AppColors.mediumGray),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.category_outlined,
                      size: 14, color: const Color(AppColors.mediumGray)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      a.categoryName ?? "-",
                      textDirection: TextDirection.rtl,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(AppColors.mediumGray),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.calendar_today,
                      size: 13, color: const Color(AppColors.mediumGray)),
                  const SizedBox(width: 4),
                  Text(
                    jalaliStr(a.publishedAt),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(AppColors.mediumGray),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

