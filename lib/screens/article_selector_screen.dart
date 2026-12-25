/// screens/article_selector_screen.dart
/// صفحه اختصاصی انتخاب اخبار برای پایش‌نامه
/// متناظر ui/reports/article_selector_dialog.py نسخه ویندوز (صفحه جداگانه)
/// ویژگی‌ها: جست‌وجوی زنده، فیلتر دسته/وضعیت/بازه تاریخ، انتخاب تکی با چک‌باکس،
/// انتخاب سریع (همه/تأییدشده‌ها/در بازه)، شمارنده انتخاب، تأیید نهایی

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';

class ArticleSelectorScreen extends StatefulWidget {
  final Set<int> initialSelected;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  const ArticleSelectorScreen({
    super.key,
    required this.initialSelected,
    this.dateFrom,
    this.dateTo,
  });

  @override
  State<ArticleSelectorScreen> createState() => _ArticleSelectorScreenState();
}

class _ArticleSelectorScreenState extends State<ArticleSelectorScreen> {
  final ArticleService _svc = ArticleService();
  final _searchCtrl = TextEditingController();

  Set<int> _selected = {};
  List<Article> _articles = [];
  List<Category> _categories = [];
  int? _categoryId;
  String? _status;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _loading = false;
  bool _touched = false; // آیا کاربر تغییری داده (برای بازگشت نتیجه)

  @override
  void initState() {
    super.initState();
    _selected = Set<int>.from(widget.initialSelected);
    _fromDate = widget.dateFrom;
    _toDate = widget.dateTo;
    _loadBase();
    _loadArticles();
  }

  Future<void> _loadBase() async {
    final cats = await _svc.getCategories();
    if (!mounted) return;
    setState(() => _categories = cats);
  }

  Future<void> _loadArticles() async {
    setState(() => _loading = true);
    try {
      final articles = await _svc.searchArticles(
        keyword: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        categoryId: _categoryId,
        status: _status,
        dateFrom: _fromDate,
        dateTo: _toDate,
        onlyActive: true,
        limit: 1000,
      );
      if (!mounted) return;
      setState(() {
        _articles = articles;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _toggle(int? articleId, bool checked) {
    if (articleId == null) return;
    setState(() {
      if (checked) {
        _selected.add(articleId);
      } else {
        _selected.remove(articleId);
      }
      _touched = true;
    });
  }

  void _selectAll() {
    setState(() {
      for (final a in _articles) {
        if (a.id != null) _selected.add(a.id!);
      }
      _touched = true;
    });
  }

  void _deselectAll() {
    setState(() {
      _selected.clear();
      _touched = true;
    });
  }

  /// فقط تأییدشده‌های لیست فعلی - متناظر _select_approved
  void _selectApproved() {
    setState(() {
      for (final a in _articles) {
        if (a.id == null) continue;
        if (a.status == "approved") {
          _selected.add(a.id!);
        } else {
          _selected.remove(a.id!);
        }
      }
      _touched = true;
    });
  }

  /// انتخاب اخبار تأییدشده در بازه تاریخ - متناظر _select_in_range
  Future<void> _selectInRange() async {
    try {
      final inRange = await _svc.searchArticles(
        status: "approved",
        dateFrom: _fromDate,
        dateTo: _toDate,
        onlyActive: true,
        limit: 1000,
      );
      setState(() {
        _selected = {for (final a in inRange) if (a.id != null) a.id!};
        _touched = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${toPersianDigits(_selected.length.toString())} خبر تأییدشده در بازه ${jalaliStr(_fromDate)} تا ${jalaliStr(_toDate)} انتخاب شد.",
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

  Future<void> _pickDate({required bool isFrom}) async {
    final base = isFrom ? _fromDate : _toDate;
    final j = base != null ? Jalali.fromDateTime(base) : todayJalali();
    int selY = j.year, selM = j.month, selD = j.day;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(isFrom ? "از تاریخ" : "تا تاریخ", textDirection: TextDirection.rtl),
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
        setState(() => isFrom ? _fromDate = g : _toDate = g);
        _loadArticles();
      } catch (_) {}
    }
  }

  void _confirm() {
    Navigator.pop(context, _selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("انتخاب اخبار برای پایش‌نامه", textDirection: TextDirection.rtl),
        actions: [
          TextButton(
            onPressed: _confirm,
            child: const Text(
              "تأیید انتخاب",
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontWeight: FontWeight.bold,
                color: Color(AppColors.accent),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // جست‌وجو
          Container(
            color: const Color(AppColors.white),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              controller: _searchCtrl,
              textDirection: TextDirection.rtl,
              onChanged: (_) => _loadArticles(),
              decoration: const InputDecoration(
                hintText: "جست‌وجو در عنوان، خلاصه یا منبع خبر…",
                prefixIcon: Icon(Icons.search, color: Color(AppColors.mediumGray)),
                isDense: true,
              ),
            ),
          ),
          // فیلترها
          Container(
            color: const Color(AppColors.white),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(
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
                    onChanged: (v) {
                      setState(() => _categoryId = v);
                      _loadArticles();
                    },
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
                    onChanged: (v) {
                      setState(() => _status = v);
                      _loadArticles();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _pickDate(isFrom: true),
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: "از", isDense: true),
                    child: Text(
                      _fromDate != null ? jalaliStr(_fromDate) : "—",
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _pickDate(isFrom: false),
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: "تا", isDense: true),
                    child: Text(
                      _toDate != null ? jalaliStr(_toDate) : "—",
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // دکمه‌های انتخاب سریع - متناظر quick_row نسخه ویندوز
          Container(
            color: const Color(AppColors.white),
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(
              children: [
                _quickBtn("انتخاب همه", Icons.select_all, _selectAll),
                const SizedBox(width: 6),
                _quickBtn("لغو همه", Icons.clear, _deselectAll),
                const SizedBox(width: 6),
                _quickBtn("فقط تأییدشده", Icons.verified_outlined, _selectApproved),
                const SizedBox(width: 6),
                _quickBtn("در بازه تاریخ", Icons.date_range, _selectInRange),
              ],
            ),
          ),
          // لیست اخبار با چک‌باکس - متناظر جدول انتخاب نسخه ویندوز
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _articles.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.filter_alt_off_outlined,
                                size: 50, color: Colors.grey.shade400),
                            const SizedBox(height: 10),
                            const Text(
                              "هیچ خبری با فیلترهای انتخاب‌شده یافت نشد.",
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
                    : ListView.separated(
                        padding: const EdgeInsets.all(10),
                        itemCount: _articles.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final a = _articles[i];
                          final checked = a.id != null && _selected.contains(a.id);
                          return Card(
                            margin: EdgeInsets.zero,
                            child: CheckboxListTile(
                              value: checked,
                              onChanged: (v) => _toggle(a.id, v == true),
                              controlAffinity: ListTileControlAffinity.leading,
                              dense: true,
                              activeColor: const Color(AppColors.success),
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              title: Text(
                                a.title,
                                textDirection: TextDirection.rtl,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(AppColors.primary),
                                  height: 1.5,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Text(
                                      "${a.categoryName ?? '-'}",
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 10.5,
                                        color: Color(AppColors.mediumGray),
                                      ),
                                    ),
                                    const Spacer(),
                                    StatusBadge(status: a.status),
                                    const SizedBox(width: 6),
                                    Text(
                                      jalaliStr(a.publishedAt),
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 10.5,
                                        color: Color(AppColors.mediumGray),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          // نوار وضعیت انتخاب - متناظر summary_label نسخه ویندوز
          Container(
            width: double.infinity,
            color: const Color(AppColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text(
                  "${toPersianDigits(_selected.length.toString())} خبر انتخاب شده",
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(AppColors.white),
                  ),
                ),
                const Spacer(),
                Text(
                  "${toPersianDigits(_articles.length.toString())} خبر در نتایج جست‌وجو",
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // دکمه تأیید شناور پایین
      bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton.icon(
              onPressed: _confirm,
              icon: const Icon(Icons.check_circle),
              label: const Text(
                "تأیید انتخاب اخبار",
                textDirection: TextDirection.rtl,
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(AppColors.success),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ),
    );
  }

  Widget _quickBtn(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(AppColors.primary)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: const Color(AppColors.primary)),
              const SizedBox(height: 2),
              Text(
                label,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 9.5,
                  color: Color(AppColors.primary),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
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
