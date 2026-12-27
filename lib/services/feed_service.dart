/// services/feed_service.dart - دریافت خودکار خبر از ربات خبر خوی
library;

import 'dart:convert';
import 'dart:io';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';
import 'article_service.dart';

class FeedService {
  static const _base = 'https://khoy-bot.alihosene125.workers.dev/46b464eff120052e44130ca1e4042c29';
  static const _sourceName = 'آذربخش';
  static bool _busy = false;

  /// کلمه‌های راهنما برای حدس دسته‌بندی
  static const _hints = {
    'اخبار حوادث': ['تصادف', 'آتش', 'حادثه', 'مصدوم', 'کشته', 'سرقت'],
    'اخبار عمرانی': ['پروژه', 'عمران', 'آسفالت', 'افتتاح', 'کلنگ', 'ساخت'],
    'اخبار آموزشی': ['مدرسه', 'دانشگاه', 'دانش‌آموز', 'آموزش'],
    'اخبار اقتصادی': ['بازار', 'قیمت', 'اقتصاد', 'تولید', 'کشاورز', 'اشتغال'],
    'اخبار فرهنگی': ['فرهنگ', 'هنر', 'جشنواره', 'مسجد', 'کتاب'],
    'اخبار سیاسی': ['انتخابات', 'نماینده', 'مجلس', 'سیاسی'],
    'اخبار اجتماعی': ['اجتماعی', 'سلامت', 'بهزیستی', 'خانواده'],
  };

  Future<String> _get(HttpClient client, Uri uri) async {
    final res = await (await client.getUrl(uri)).close();
    if (res.statusCode != 200) throw Exception('خطای سرور: ${res.statusCode}');
    return res.transform(utf8.decoder).join();
  }

  Future<String?> _download(HttpClient client, Uri uri) async {
    try {
      final res = await (await client.getUrl(uri)).close();
      if (res.statusCode != 200) return null;
      final bytes = await res.fold<List<int>>([], (all, part) => all..addAll(part));
      final dir = await DatabaseHelper.instance.imagesDir();
      final file = File('$dir/img_${DateTime.now().microsecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (_) {
      return null; // خبر بدون تصویر هم ثبت می‌شود
    }
  }

  /// خبرهای تازه را ثبت می‌کند و تعدادشان را برمی‌گرداند
  Future<int> fetch({int days = 7, int? userId}) async {
    if (_busy) return 0;
    _busy = true;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final db = await DatabaseHelper.instance.database;
      final svc = ArticleService();
      final categories = await svc.getCategories();
      final region = await db.query('regions', where: 'name = ?', whereArgs: ['خوی']);
      final source = await db.query('sources', where: 'name = ?', whereArgs: [_sourceName]);
      final sourceId = source.isNotEmpty
          ? source.first['id'] as int
          : await db.insert('sources', {
              'name': _sourceName,
              'source_type': 'telegram',
              'url': 'https://t.me/AzarBakhish_ir',
              'is_active': 1,
              'created_at': dbDateTime(DateTime.now()),
              'updated_at': dbDateTime(DateTime.now()),
            });

      var added = 0;
      int? before;
      for (var page = 0; page < 10; page++) {
        final uri = Uri.parse('$_base/news?days=$days${before == null ? '' : '&before=$before'}');
        final data = jsonDecode(await _get(client, uri)) as Map<String, dynamic>;
        for (final item in data['items'] as List) {
          final url = item['url'] as String;
          // خبرهای حذف‌شده هم دوباره وارد نمی‌شوند
          final dup = await db.query('articles', where: 'source_url = ?', whereArgs: [url], limit: 1);
          if (dup.isNotEmpty) continue;

          final text = (item['text'] as String).trim();
          final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
          if (lines.isEmpty) continue;
          final title = lines.first.trim();
          final body = lines.length > 1 ? lines.skip(1).join('\n') : title;

          var categoryName = 'اخبار شهرستان';
          for (final e in _hints.entries) {
            if (e.value.any(text.contains)) {
              categoryName = e.key;
              break;
            }
          }
          final category = categories.where((c) => c.name == categoryName);

          final images = <String>[];
          for (final p in (item['photos'] as List).take(4)) {
            final path = await _download(client, Uri.parse('$_base/img?u=${Uri.encodeQueryComponent(p as String)}'));
            if (path != null) images.add(path);
          }
          final tags = RegExp(r'#(\S+)').allMatches(text).map((m) => m.group(1)!.replaceAll('_', ' '));

          await svc.addArticle(
            Article(
              title: title.length > 500 ? title.substring(0, 500) : title,
              summary: body.length > 300 ? '${body.substring(0, 300)}…' : body,
              content: body,
              sourceName: _sourceName,
              sourceId: sourceId,
              sourceUrl: url,
              publishedAt: DateTime.parse(item['date'] as String).toLocal(),
              categoryId: category.isEmpty ? null : category.first.id,
              geoScope: 'local',
              locationName: 'خوی',
              regionId: region.isEmpty ? null : region.first['id'] as int,
              keywords: {'خوی', ...tags}.join(','),
              imagePath: images.isEmpty ? null : images.join('|'),
              status: 'approved',
            ),
            userId: userId,
          );
          added++;
        }
        before = data['next'] as int?;
        if (before == null) break;
      }
      return added;
    } finally {
      client.close();
      _busy = false;
    }
  }
}
