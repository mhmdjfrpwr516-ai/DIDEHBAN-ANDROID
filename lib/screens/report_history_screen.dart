/// screens/report_history_screen.dart
/// تاریخچه پایش‌نامه‌ها - متناظر _build_history_tab نسخه ویندوز
/// مشاهده، اشتراک‌گذاری مجدد فایل PDF و حذف پایش‌نامه

import '../core/data_bus.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/audit_service.dart';
import '../services/report_service.dart';

class ReportHistoryScreen extends StatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  final ReportService _svc = ReportService();
  final AuditService _audit = AuditService();
  List<Report> _reports = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final reports = await _svc.getHistory();
    if (!mounted) return;
    setState(() {
      _reports = reports;
      _loading = false;
    });
  }

  /// کپی اخبار گزارش برای ساخت گزارش جدید
  Future<void> _copyToNew(Report r) async {
    final articles = await _svc.getReportArticles(r.id!);
    AppState.instance.pendingCopyIds = [
      for (final a in articles) if (a.id != null) a.id!,
    ];
    notifyDataChanged();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        "${toPersianDigits(articles.length.toString())} خبر آماده کپی شد؛ به تب «پایش‌نامه» برگردید.",
        textDirection: TextDirection.rtl,
      ),
    ));
    Navigator.pop(context);
  }

  Future<void> _delete(Report r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف پایش‌نامه", textDirection: TextDirection.rtl),
        content: Text(
          "آیا از حذف پایش‌نامه «${r.title}» مطمئن هستید؟ فایل PDF آن هم حذف می‌شود.",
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
    if (confirmed == true) {
      await _svc.deleteReport(r.id!);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "report_delete",
          entityType: "report",
          entityId: r.id,
          description: r.title);
      _load();
    }
  }

  Future<void> _share(Report r) async {
    if (r.pdfPath != null && File(r.pdfPath!).existsSync()) {
      await Share.shareXFiles([XFile(r.pdfPath!)],
          text: "پایش‌نامه ${r.title}");
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("فایل PDF یافت نشد.", textDirection: TextDirection.rtl),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("تاریخچه پایش‌نامه‌ها", textDirection: TextDirection.rtl),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
            tooltip: "بازخوانی",
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _reports.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.picture_as_pdf_outlined,
                          size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      const Text(
                        "هنوز پایش‌نامه‌ای تولید نشده است.",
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
                  padding: const EdgeInsets.all(12),
                  itemCount: _reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    final r = _reports[i];
                    final fileExists =
                        r.pdfPath != null && File(r.pdfPath!).existsSync();
                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.title,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(AppColors.primary),
                                    ),
                                  ),
                                ),
                                Text(
                                  r.reportNumber ?? "-",
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11,
                                    color: Color(AppColors.mediumGray),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "تاریخ گزارش: ${jalaliStr(DateTime.tryParse(r.reportDate))}"
                              " | بازه: ${jalaliStr(DateTime.tryParse(r.periodStart ?? ""))} تا ${jalaliStr(DateTime.tryParse(r.periodEnd ?? ""))}",
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11.5,
                                color: Color(AppColors.darkGray),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${toPersianDigits(r.articlesCount.toString())} خبر | تولید: ${jalaliDateTime(r.generatedAt)}",
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                color: Color(AppColors.mediumGray),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: fileExists ? () => _share(r) : null,
                                    icon: const Icon(Icons.share, size: 16),
                                    label: const Text(
                                      "اشتراک‌گذاری PDF",
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _copyToNew(r),
                                    icon: const Icon(Icons.copy_all_outlined,
                                        size: 16),
                                    label: const Text(
                                      "کپی به گزارش جدید",
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Color(AppColors.danger)),
                                  onPressed: () => _delete(r),
                                  tooltip: "حذف",
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
