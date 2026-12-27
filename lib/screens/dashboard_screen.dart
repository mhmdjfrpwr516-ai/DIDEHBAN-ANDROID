/// screens/dashboard_screen.dart
/// داشبورد آماری پیشرفته - متناظر ui/dashboard/dashboard_view.py
/// کارت‌های آمار + نمودار دسته‌بندی + نمودار منطقه + روند ۳۰ روزه + تفکیک وضعیت

import '../core/data_bus.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../services/article_service.dart';
import 'analysis_screen.dart';
import 'archive_screen.dart';
import 'backup_screen.dart';
import 'review_screen.dart';
import 'sources_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with AutomaticKeepAliveClientMixin {
  final ArticleService _svc = ArticleService();
  Map<String, int>? _stats;
  List<Map<String, Object?>> _byCategory = [];
  List<Map<String, Object?>> _byRegion = [];
  List<Map<String, Object?>> _trend = [];
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    dataRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    dataRevision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final stats = await _svc.getStats();
      final cats = await _svc.countByCategory();
      final regions = await _svc.countByRegion();
      final trend = await _svc.trendByDay(days: 30);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _byCategory = cats;
        _byRegion = regions;
        _trend = trend;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final s = _stats!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // دسترسی سریع به قابلیت‌ها
          Wrap(spacing: 8, children: [
            for (final (label, icon, screen) in const [
              ('آرشیو', Icons.search, ArchiveScreen()),
              ('بررسی و تأیید', Icons.fact_check, ReviewScreen()),
              ('تحلیل', Icons.insights, AnalysisScreen()),
              ('منابع', Icons.source_outlined, SourcesScreen()),
              ('پشتیبان', Icons.backup_outlined, BackupScreen()),
            ])
              ActionChip(
                avatar: Icon(icon, size: 18),
                label: Text(label),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => screen)),
              ),
          ]),
          const SizedBox(height: 10),
          // کارت خوش‌آمد - متناظر هدر داشبورد
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(AppColors.primary),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppConstants.appShortTitle,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(AppColors.white),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "امروز: ${jalaliStrLong(DateTime.now())}",
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // کارت‌های آمار - متناظر StatCard ها
          Row(
            children: [
              Expanded(
                child: StatCard(
                    title: "کل اخبار",
                    value: toPersianDigits("${s["total"]}"),
                    color: AppColors.primary,
                    icon: Icons.article),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                    title: "اخبار امروز",
                    value: toPersianDigits("${s["today"]}"),
                    color: AppColors.accent,
                    icon: Icons.today),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatCard(
                    title: "تأییدشده",
                    value: toPersianDigits("${s["approved"]}"),
                    color: AppColors.success,
                    icon: Icons.check_circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                    title: "در انتظار بررسی",
                    value: toPersianDigits("${s["pending"]}"),
                    color: AppColors.warning,
                    icon: Icons.hourglass_top),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatCard(
                    title: "ردشده",
                    value: toPersianDigits("${s["rejected"]}"),
                    color: AppColors.danger,
                    icon: Icons.cancel),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                    title: "پیش‌نویس",
                    value: toPersianDigits("${s["draft"]}"),
                    color: AppColors.mediumGray,
                    icon: Icons.edit_note),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatCard(
                    title: "اخبار مهم",
                    value: toPersianDigits("${s["important"]}"),
                    color: AppColors.warning,
                    icon: Icons.star),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                    title: "پایش‌نامه‌ها",
                    value: toPersianDigits("${s["reports"]}"),
                    color: AppColors.info,
                    icon: Icons.picture_as_pdf),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // نمودار دسته‌بندی‌ها - متناظر get_count_by_category
          _sectionTitle("اخبار بر اساس دسته‌بندی"),
          _byCategory.isEmpty
              ? _emptyBox("هنوز خبری ثبت نشده است.")
              : Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      height: 230,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _maxCatValue() * 1.2,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                                "${toPersianDigits(rod.toY.toStringAsFixed(0))} خبر",
                                const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    color: Color(AppColors.white),
                                    fontSize: 11),
                              ),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 62,
                                getTitlesWidget: (v, meta) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= _byCategory.length) {
                                    return const SizedBox.shrink();
                                  }
                                  String name =
                                      (_byCategory[i]["name"] ?? "-") as String;
                                  if (name.length > 9) name = "${name.substring(0, 9)}…";
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: SizedBox(
                                      width: 46,
                                      child: Text(
                                        name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 8.5,
                                          color: Color(AppColors.darkGray),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: [
                            for (int i = 0; i < _byCategory.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: ((_byCategory[i]["count"] ?? 0) as int).toDouble(),
                                    width: 14,
                                    borderRadius: BorderRadius.circular(3),
                                    color: i % 3 == 0
                                        ? const Color(AppColors.primary)
                                        : (i % 3 == 1
                                            ? const Color(AppColors.secondary)
                                            : const Color(AppColors.accent)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          // نمودار تفکیک منطقه - مأموریت بخش ۳
          _sectionTitle("اخبار بر اساس منطقه"),
          _byRegion.isEmpty
              ? _emptyBox("هنوز خبری با منطقه ثبت نشده است.")
              : Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      height: 230,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _maxRegionValue() * 1.2,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, gi, rod, ri) =>
                                  BarTooltipItem(
                                "${toPersianDigits(rod.toY.toStringAsFixed(0))} خبر",
                                const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    color: Color(AppColors.white),
                                    fontSize: 11),
                              ),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 56,
                                getTitlesWidget: (v, meta) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= _byRegion.length) {
                                    return const SizedBox.shrink();
                                  }
                                  String name =
                                      (_byRegion[i]["name"] ?? "-") as String;
                                  if (name.length > 9) {
                                    name = "${name.substring(0, 9)}…";
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: SizedBox(
                                      width: 46,
                                      child: Text(
                                        name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 8.5,
                                          color: Color(AppColors.darkGray),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: [
                            for (int i = 0; i < _byRegion.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: ((_byRegion[i]["count"] ?? 0) as int)
                                        .toDouble(),
                                    width: 14,
                                    borderRadius: BorderRadius.circular(3),
                                    color: const Color(AppColors.secondary),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          // نمودار روند زمانی - مأموریت بخش ۳ (نمودار بازه‌های زمانی)
          _sectionTitle("روند ثبت اخبار (۳۰ روز اخیر)"),
          _trend.isEmpty
              ? _emptyBox("در ۳۰ روز اخیر خبری ثبت نشده است.")
              : Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      height: 190,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: [
                                for (int i = 0; i < _trend.length; i++)
                                  FlSpot(
                                      i.toDouble(),
                                      ((_trend[i]["count"] as int?) ?? 0)
                                          .toDouble()),
                              ],
                              isCurved: true,
                              color: const Color(AppColors.primary),
                              barWidth: 2.5,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                color: const Color(AppColors.primary)
                                    .withOpacity(0.12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          // تفکیک وضعیت‌ها - متناظر get_count_by_status
          _sectionTitle("تفکیک وضعیت اخبار"),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _statusRow("تأییدشده", s["approved"] ?? 0, AppColors.success, s["total"] ?? 1),
                  _statusRow("در انتظار بررسی", s["pending"] ?? 0, AppColors.warning, s["total"] ?? 1),
                  _statusRow("ردشده", s["rejected"] ?? 0, AppColors.danger, s["total"] ?? 1),
                  _statusRow("پیش‌نویس", s["draft"] ?? 0, AppColors.mediumGray, s["total"] ?? 1),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );

  Widget _emptyBox(String msg) => Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              msg,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: Color(AppColors.mediumGray)),
            ),
          ),
        ),
      );

  double _maxCatValue() {
    double mx = 1;
    for (final c in _byCategory) {
      mx = mx < ((c["count"] ?? 0) as int) ? ((c["count"] ?? 0) as int).toDouble() : mx;
    }
    return mx;
  }

  double _maxRegionValue() {
    double mx = 1;
    for (final c in _byRegion) {
      mx = mx < ((c["count"] ?? 0) as int) ? ((c["count"] ?? 0) as int).toDouble() : mx;
    }
    return mx;
  }

  Widget _statusRow(String label, int value, int color, int grandTotal) {
    final total = grandTotal > 0 ? grandTotal : 1;
    final ratio = (value / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: Color(AppColors.darkGray),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: const Color(AppColors.lightGray),
                borderRadius: BorderRadius.circular(5),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(color),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              toPersianDigits("$value"),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
