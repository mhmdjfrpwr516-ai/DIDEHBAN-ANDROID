/// screens/review_screen.dart
/// بررسی و تأیید اخبار - متناظر ui/review/review_view.py ویندوز
/// تأیید یا رد خبر با نظر کارشناس (نظر برای رد خبر الزامی است)

import '../core/guard.dart';
import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/audit_service.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final ArticleService _svc = ArticleService();
  final AuditService _audit = AuditService();
  String _filter = "pending";
  List<Article> _articles = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await _svc.searchArticles(
      status: _filter == "all" ? null : _filter,
      limit: 300,
    );
    if (!mounted) return;
    setState(() {
      _articles = list;
      _loading = false;
    });
  }

  Future<void> _review(Article a, bool approve) async {
    if (!allow(context, AppState.instance.canReview)) return;
    final commentCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(approve ? Icons.check_circle : Icons.cancel,
                color: approve
                    ? const Color(AppColors.success)
                    : const Color(AppColors.danger),
                size: 20),
            const SizedBox(width: 8),
            Text(approve ? "تأیید خبر" : "رد خبر"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontFamily: vazir,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            const SizedBox(height: 12),
            TextFormField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: approve
                    ? "نظر کارشناس (اختیاری)"
                    : "دلیل رد خبر (الزامی)",
                hintText: "مثال: منبع نامعتبر است / متن نیازمند اصلاح",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approve
                  ? const Color(AppColors.success)
                  : const Color(AppColors.danger),
            ),
            onPressed: () {
              if (!approve && commentCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                    content: Text("برای رد خبر، ذکر دلیل الزامی است.")));
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: Text(approve ? "تأیید" : "رد"),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _svc.setStatus(a.id!, approve ? "approved" : "rejected",
        comment: commentCtrl.text.trim().isEmpty ? null : commentCtrl.text.trim(),
        reviewerId: AppState.instance.currentUser?.id);
    await _audit.log(
        userId: AppState.instance.currentUser?.id,
        username: AppState.instance.currentUser?.username,
        action: "article_review",
        entityType: "article",
        entityId: a.id,
        description:
            "${approve ? "تأیید" : "رد"} خبر: ${a.title}");
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "خبر با موفقیت ${approve ? "تأیید" : "رد"} شد.")));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("بررسی و تأیید اخبار")),
        body: Column(
          children: [
            // فیلتر وضعیت
            Padding(
              padding: const EdgeInsets.all(10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final e in {
                      "pending": "در انتظار بررسی",
                      "approved": "تأییدشده",
                      "rejected": "ردشده",
                      "draft": "پیش‌نویس",
                      "all": "همه",
                    }.entries)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(e.value),
                          selected: _filter == e.key,
                          onSelected: (_) {
                            setState(() => _filter = e.key);
                            _load();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _articles.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.inbox_outlined, size: 52,
                                  color: Color(AppColors.mediumGray)),
                              SizedBox(height: 10),
                              Text("موردی برای نمایش وجود ندارد",
                                  style: TextStyle(fontFamily: vazir)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _articles.length,
                            itemBuilder: (ctx, i) {
                              final a = _articles[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          StatusBadge(status: a.status),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              a.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontFamily: vazir,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13.5),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        "منبع: ${a.sourceName ?? "—"} | دسته: ${a.categoryName ?? "—"}",
                                        style: const TextStyle(
                                            fontFamily: vazir,
                                            fontSize: 12,
                                            color: Color(AppColors.mediumGray)),
                                      ),
                                      if ((a.reviewComment ?? "").isNotEmpty)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 4),
                                          child: Text(
                                            "نظر قبلی: ${a.reviewComment}",
                                            style: const TextStyle(
                                                fontFamily: vazir,
                                                fontSize: 11.5,
                                                fontStyle: FontStyle.italic),
                                          ),
                                        ),
                                      if (a.status == "pending" ||
                                          a.status == "draft")
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () =>
                                                      _review(a, true),
                                                  style: ElevatedButton
                                                      .styleFrom(
                                                    backgroundColor: const Color(
                                                        AppColors.success),
                                                  ),
                                                  icon: const Icon(
                                                      Icons.check, size: 18),
                                                  label: const Text("تأیید خبر",
                                                      style: TextStyle(
                                                          fontFamily: vazir)),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () =>
                                                      _review(a, false),
                                                  style: ElevatedButton
                                                      .styleFrom(
                                                    backgroundColor: const Color(
                                                        AppColors.danger),
                                                  ),
                                                  icon: const Icon(Icons.close,
                                                      size: 18),
                                                  label: const Text("رد خبر",
                                                      style: TextStyle(
                                                          fontFamily: vazir)),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
