/// services/analysis_service.dart
/// سرویس تحلیل آفلاین اخبار - متناظر services/analysis_service.py
/// استخراج کلیدواژه، تشابه عناوین (Jaccard)، روند زمانی و فراوانی منابع

import '../core/constants.dart';
import '../core/jalali.dart';
import '../models/models.dart';
import 'article_service.dart';

class AnalysisService {
  final ArticleService _articles = ArticleService();

  /// توکنایز متن فارسی: جدا کردن کلمات، حذف علائم
  static List<String> tokenize(String text) {
    final cleaned = text
        .replaceAll(RegExp(r'[\u200c\u200f\u200e]'), ' ')
        .replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z0-9]+'), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.trim())
        .where((w) => w.length >= 3 && !stopWords.contains(w))
        .toList();
  }

  /// استخراج کلیدواژه‌های پرتکرار - متناظر extract_top_keywords
  Future<List<Map<String, Object?>>> extractTopKeywords({int limit = 25}) async {
    final articles = await _articles.searchArticles(limit: 2000);
    final counter = <String, int>{};
    for (final a in articles) {
      final text = [
        a.title,
        a.summary ?? "",
        a.keywords ?? "",
      ].join(" ");
      for (final w in tokenize(text)) {
        counter[w] = (counter[w] ?? 0) + 1;
      }
    }
    final words = counter.entries.where((e) => e.value >= 2).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = words.fold<int>(0, (s, e) => s + e.value);
    if (total == 0) return [];
    return words
        .take(limit)
        .map((e) => {
              "word": e.key,
              "count": e.value,
              "frequency": (e.value / total * 100).toStringAsFixed(1),
            })
        .toList();
  }

  /// شناسایی اخبار با عناوین مشابه - متناظر detect_similar_articles
  Future<List<Map<String, Object?>>> detectSimilarArticles(
      {double threshold = 0.6, int limit = 20}) async {
    final articles = await _articles.searchArticles(limit: 1000);
    final tokenized = <(Article, Set<String>)>[];
    for (final a in articles) {
      tokenized.add((a, tokenize(a.title).toSet()));
    }
    final pairs = <Map<String, Object?>>[];
    for (int i = 0; i < tokenized.length; i++) {
      for (int j = i + 1; j < tokenized.length; j++) {
        final (a1, t1) = tokenized[i];
        final (a2, t2) = tokenized[j];
        if (t1.isEmpty || t2.isEmpty) continue;
        final sim = jaccard(t1, t2);
        if (sim >= threshold) {
          pairs.add({
            "id1": a1.id,
            "title1": a1.title,
            "id2": a2.id,
            "title2": a2.title,
            "similarity": (sim * 100).toStringAsFixed(1),
          });
        }
      }
    }
    pairs.sort((a, b) =>
        double.parse(b["similarity"].toString())
            .compareTo(double.parse(a["similarity"].toString())));
    return pairs.take(limit).toList();
  }

  /// شباهت Jaccard بین دو مجموعه توکن
  static double jaccard(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final inter = a.intersection(b).length;
    final union = a.union(b).length;
    return union == 0 ? 0 : inter / union;
  }

  /// الگوی انتشار بر اساس روز هفته - متناظر analyze_publishing_pattern
  Future<List<Map<String, Object?>>> byWeekday() async {
    final articles = await _articles.searchArticles(limit: 2000);
    final counter = <String, int>{};
    const names = ["شنبه", "یکشنبه", "دوشنبه", "سه‌شنبه", "چهارشنبه", "پنجشنبه", "جمعه"];
    for (final a in articles) {
      final dt = a.publishedAt ?? a.registeredAt;
      if (dt == null) continue;
      // DateTime.weekday: شنبه=6 در تقویم ایران؛ تبدیل
      final idx = _persianWeekdayIndex(dt);
      counter[names[idx]] = (counter[names[idx]] ?? 0) + 1;
    }
    return names.map((n) => {"day": n, "count": counter[n] ?? 0}).toList();
  }

  static int _persianWeekdayIndex(DateTime dt) {
    // شنبه اول هفته: weekday 6 (Saturday) => index 0
    return (dt.weekday + 1) % 7; // Saturday(6) -> 0, Sunday(7%7=0) -> 1 ...
  }

  /// خلاصه آماری کلی - متناظر statistical_summary
  Future<Map<String, Object?>> statisticalSummary() async {
    final stats = await _articles.getStats();
    final cats = await _articles.countByCategory();
    final regions = await _articles.countByRegion();
    final sources = await _articles.sourceFrequency();
    final weekdays = await _articles.trendByDay(days: 7);
    return {
      "stats": stats,
      "categories": cats,
      "regions": regions,
      "sources": sources,
      "recentTrend": weekdays,
    };
  }

  /// تاریخ شمسی امروز (کمکی برای نمایش)
  String todayJalali() => jalaliStr(DateTime.now());
}
