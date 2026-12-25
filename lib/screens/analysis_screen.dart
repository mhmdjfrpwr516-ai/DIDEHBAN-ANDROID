/// screens/analysis_screen.dart
/// تحلیل آماری آفلاین - متناظر ui/analysis/analysis_view.py و services/analysis_service.py
/// کلیدواژه‌های پرتکرار، توزیع دسته/منطقه/منبع، روند هفتگی، اخبار مشابه

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../services/analysis_service.dart';
import '../services/article_service.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  final AnalysisService _analysis = AnalysisService();
  final ArticleService _articles = ArticleService();

  List<Map<String, Object?>> _keywords = [];
  List<Map<String, Object?>> _cats = [];
  List<Map<String, Object?>> _regions = [];
  List<Map<String, Object?>> _sources = [];
  List<Map<String, Object?>> _trend = [];
  List<Map<String, Object?>> _similar = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final kw = await _analysis.extractTopKeywords(limit: 24);
      final cats = await _articles.countByCategory();
      final regions = await _articles.countByRegion();
      final sources = await _articles.sourceFrequency(limit: 10);
      final trend = await _articles.trendByDay(days: 14);
      final similar = await _analysis.detectSimilarArticles();
      if (!mounted) return;
      setState(() {
        _keywords = kw;
        _cats = cats;
        _regions = regions;
        _sources = sources;
        _trend = trend;
        _similar = similar;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("خطا در تحلیل: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("تحلیل آماری")),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    _card(
                      title: "کلیدواژه‌های پرتکرار",
                      child: _keywords.isEmpty
                          ? const _EmptyHint()
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final k in _keywords)
                                  Chip(
                                    label: Text(
                                      "${k["word"]} (${toPersianDigits(k["count"].toString())})",
                                      style: const TextStyle(
                                          fontFamily: vazir, fontSize: 12),
                                    ),
                                    backgroundColor: const Color(AppColors.primary)
                                        .withOpacity(0.07),
                                  ),
                              ],
                            ),
                    ),
                    _card(
                      title: "توزیع بر اساس دسته‌بندی",
                      child: _catRegionChart(_cats),
                    ),
                    _card(
                      title: "توزیع بر اساس منطقه",
                      child: _catRegionChart(_regions, barColor: AppColors.secondary),
                    ),
                    _card(
                      title: "فراوانی منابع خبری",
                      child: _sources.isEmpty
                          ? const _EmptyHint()
                          : Column(
                              children: [
                                for (final s in _sources)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 110,
                                          child: Text(
                                            "${s["name"]}",
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontFamily: vazir, fontSize: 12),
                                          ),
                                        ),
                                        Expanded(
                                          child: LinearProgressIndicator(
                                            value: _maxScaled(_sources, s["count"]),
                                            minHeight: 8,
                                            backgroundColor:
                                                const Color(AppColors.lightGray),
                                            color: const Color(AppColors.accent),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          toPersianDigits(s["count"].toString()),
                                          style: const TextStyle(
                                              fontFamily: vazir,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    _card(
                      title: "روند ثبت اخبار (۱۴ روز اخیر)",
                      child: _trend.isEmpty
                          ? const _EmptyHint()
                          : SizedBox(
                              height: 170,
                              child: _trend.isEmpty
                                  ? const SizedBox()
                                  : LineChart(
                                      LineChartData(
                                        gridData: const FlGridData(show: false),
                                        titlesData: const FlTitlesData(show: false),
                                        borderData: FlBorderData(show: false),
                                        lineBarsData: [
                                          LineChartBarData(
                                            spots: _trend
                                                .asMap()
                                                .entries
                                                .map((e) => FlSpot(
                                                    e.key.toDouble(),
                                                    (e.value["count"] as int?)
                                                            ?.toDouble() ??
                                                        0))
                                                .toList(),
                                            isCurved: true,
                                            color: const Color(AppColors.primary),
                                            barWidth: 2.5,
                                            dotData: const FlDotData(show: true),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                    ),
                    _card(
                      title: "عناوین مشابه (احتمال خبر تکراری)",
                      child: _similar.isEmpty
                          ? const _EmptyHint()
                          : Column(
                              children: [
                                for (final s in _similar.take(10))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "${s["title1"]}",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontFamily: vazir, fontSize: 12.5),
                                        ),
                                        Row(
                                          children: [
                                            const Icon(Icons.swap_vert,
                                                size: 14,
                                                color: Color(AppColors.mediumGray)),
                                            Expanded(
                                              child: Text(
                                                "${s["title2"]}",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontFamily: vazir,
                                                    fontSize: 12.5,
                                                    color: Color(AppColors.mediumGray)),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(AppColors.warning)
                                                    .withOpacity(0.15),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                "${toPersianDigits(s["similarity"].toString())}٪ مشابه",
                                                style: const TextStyle(
                                                    fontFamily: vazir,
                                                    fontSize: 11,
                                                    color: Color(AppColors.warning)),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Divider(height: 10),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  double _maxScaled(List<Map<String, Object?>> list, Object? count) {
    int max = 1;
    for (final e in list) {
      final c = (e["count"] as int?) ?? 0;
      if (c > max) max = c;
    }
    final c = (count as int?) ?? 0;
    return max == 0 ? 0 : c / max;
  }

  Widget _catRegionChart(List<Map<String, Object?>> data, {int barColor = AppColors.primary}) {
    if (data.isEmpty) return const _EmptyHint();
    final shown = data.take(7).toList();
    return SizedBox(
      height: 60.0 + shown.length * 34,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: _maxCount(shown) * 1.25 + 1,
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (v, meta) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= shown.length) {
                    return const SizedBox();
                  }
                  String label = "${shown[idx]["name"]}";
                  if (label.length > 10) label = "${label.substring(0, 10)}…";
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(label,
                        style: const TextStyle(
                            fontFamily: vazir, fontSize: 9.5)),
                  );
                },
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (int i = 0; i < shown.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: ((shown[i]["count"] as int?) ?? 0).toDouble(),
                  width: 16,
                  borderRadius: BorderRadius.circular(3),
                  color: Color(barColor),
                ),
              ]),
          ],
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                "${shown[group.x.toInt()]["name"]}: ${toPersianDigits(rod.toY.toInt().toString())}",
                const TextStyle(fontFamily: vazir, fontSize: 11),
              ),
            ),
          ),
        ),
      ),
    );
  }

  int _maxCount(List<Map<String, Object?>> data) {
    int m = 1;
    for (final e in data) {
      final c = (e["count"] as int?) ?? 0;
      if (c > m) m = c;
    }
    return m;
  }

  Widget _card({required String title, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 4, height: 16, color: const Color(AppColors.accent)),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontFamily: vazir,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(AppColors.primary))),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: const [
          Icon(Icons.info_outline, size: 16, color: Color(AppColors.mediumGray)),
          SizedBox(width: 6),
          Text("داده‌ای برای نمایش وجود ندارد",
              style: TextStyle(fontFamily: vazir, fontSize: 12.5)),
        ],
      ),
    );
  }
}
