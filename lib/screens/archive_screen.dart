/// screens/archive_screen.dart
/// آرشیو و جست‌وجوی پیشرفته - متناظر ماژول آرشیو نسخه ویندوز
/// فیلتر ترکیبی: کلیدواژه + دسته + وضعیت + بازه تاریخ شمسی + منبع

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/entity_service.dart';
import 'article_detail_screen.dart';

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen>
    with AutomaticKeepAliveClientMixin {
  final ArticleService _svc = ArticleService();
  final _searchCtrl = TextEditingController();

  List<Article> _results = [];
  List<Category> _categories = [];
  List<Region> _regions = [];
  int? _categoryId;
  int? _regionId;
  bool _onlyImportant = false;
  String? _status;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _searched = false;
  bool _loading = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadBase();
  }

  Future<void> _loadBase() async {
    final cats = await _svc.getCategories();
    final regions = await EntityService().getRegions();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _regions = regions;
    });
  }

  Future<void> _search() async {
    setState(() => _loading = true);
    try {
      final results = await _svc.searchArticles(
        keyword: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        categoryId: _categoryId,
        regionId: _regionId,
        status: _status,
        onlyImportant: _onlyImportant ? true : null,
        dateFrom: _fromDate,
        dateTo: _toDate,
        onlyActive: true,
        limit: 1000,
      );
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
        _searched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final base = isFrom ? _fromDate : _toDate;
    final j = base != null ? Jalali.fromDateTime(base) : todayJalali();
    int selY = j.year, selM = j.month, selD = j.day;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(isFrom ? "تاریخ شروع" : "تاریخ پایان",
              textDirection: TextDirection.rtl),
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
                          DropdownMenuItem(value: d, child: Text(toPersianDigits("$d"))),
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
        setState(() {
          if (isFrom) {
            _fromDate = g;
          } else {
            _toDate = g;
          }
        });
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // پنل فیلتر پیشرفته
        Container(
          color: const Color(AppColors.white),
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  hintText: "کلیدواژه جست‌وجو…",
                  prefixIcon: Icon(Icons.search, color: Color(AppColors.mediumGray)),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      value: _categoryId,
                      isDense: true,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: "دسته‌بندی", isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("همه", textDirection: TextDirection.rtl)),
                        ..._categories.map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontSize: 11.5)),
                            )),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _status,
                      isDense: true,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: "وضعیت", isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("همه", textDirection: TextDirection.rtl)),
                        ...articleStatus.entries.map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontSize: 11.5)),
                            )),
                      ],
                      onChanged: (v) => setState(() => _status = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // منطقه و علامت مهم
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      value: _regionId,
                      isDense: true,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: "منطقه", isDense: true),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("همه مناطق", textDirection: TextDirection.rtl)),
                        ..._regions.map((r) => DropdownMenuItem(
                              value: r.id,
                              child: Text(r.name,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(fontSize: 11.5)),
                            )),
                      ],
                      onChanged: (v) => setState(() => _regionId = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text("فقط مهم",
                        style: TextStyle(fontFamily: vazir, fontSize: 11.5)),
                    selected: _onlyImportant,
                    onSelected: (v) => setState(() => _onlyImportant = v),
                    avatar: const Icon(Icons.star,
                        size: 14, color: Color(AppColors.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // بازه تاریخ شمسی
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isFrom: true),
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: "از تاریخ", isDense: true),
                        child: Text(
                          _fromDate != null ? jalaliStr(_fromDate) : "—",
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isFrom: false),
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: "تا تاریخ", isDense: true),
                        child: Text(
                          _toDate != null ? jalaliStr(_toDate) : "—",
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _search,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text("جست‌وجو", textDirection: TextDirection.rtl),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _searchCtrl.clear();
                        _categoryId = null;
                        _status = null;
                        _fromDate = null;
                        _toDate = null;
                        _results = [];
                        _searched = false;
                      });
                    },
                    icon: const Icon(Icons.clear_all, size: 18),
                    label: const Text("پاک‌کردن", textDirection: TextDirection.rtl),
                  ),
                ],
              ),
            ],
          ),
        ),
        // نتایج
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : !_searched
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.manage_search,
                              size: 56, color: Colors.grey.shade400),
                          const SizedBox(height: 10),
                          const Text(
                            "فیلترها را تنظیم کنید و روی «جست‌وجو» بزنید",
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: Color(AppColors.mediumGray),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _results.isEmpty
                      ? const Center(
                          child: Text(
                            "هیچ خبری با این فیلترها یافت نشد.",
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: Color(AppColors.mediumGray),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Container(
                              color: const Color(AppColors.rowAlt),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              child: Row(
                                children: [
                                  Text(
                                    "${toPersianDigits(_results.length.toString())} خبر یافت شد",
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
                            Expanded(
                              child: ListView.separated(
                                padding: const EdgeInsets.all(12),
                                itemCount: _results.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (ctx, i) {
                                  final a = _results[i];
                                  return Card(
                                    margin: EdgeInsets.zero,
                                    child: InkWell(
                                      onTap: () async {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  ArticleDetailScreen(articleId: a.id!)),
                                        );
                                        _search();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    a.title,
                                                    textDirection: TextDirection.rtl,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontFamily: 'Vazirmatn',
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w600,
                                                      color: Color(AppColors.primary),
                                                      height: 1.5,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                StatusBadge(status: a.status),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Text(
                                                  "${a.categoryName ?? '-'} | ${a.sourceName ?? '-'}",
                                                  textDirection: TextDirection.rtl,
                                                  style: const TextStyle(
                                                    fontFamily: 'Vazirmatn',
                                                    fontSize: 11,
                                                    color: Color(AppColors.mediumGray),
                                                  ),
                                                ),
                                                const Spacer(),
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
                                },
                              ),
                            ),
                          ],
                        ),
        ),
      ],
    );
  }

  String _monthName(int m) {
    const names = [
      "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
      "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند",
    ];
    return names[m - 1];
  }
}
