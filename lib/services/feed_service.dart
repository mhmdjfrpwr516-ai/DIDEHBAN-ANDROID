/// services/feed_service.dart - دریافت خودکار خبر از ربات خبر خوی
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/data_bus.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../core/persian_text.dart';
import '../models/models.dart';
import 'ad_detector.dart';
import 'article_service.dart';

class FeedService {
  static const _base = 'https://khoy-bot.alihosene125.workers.dev/46b464eff120052e44130ca1e4042c29';
  static const defaultChannel = 'AzarBakhish_ir';

  /// هر کانال به شکل «آیدی» یا «آیدی=نام»
  static List<String> split(String? v) => (v ?? '')
      .split(RegExp(r'[\n,،]'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  static Set<String> _words(String t) => t
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .split(RegExp(r'[^\u0600-\u06FFa-zA-Z0-9]+|[،؛؟]'))
      .where((w) => w.length > 2)
      .toSet();

  /// شباهت دو متن از روی کلمات مشترک (۰ تا ۱)
  static double similarity(Set<String> a, Set<String> b) {
    if (a.length < 6 || b.length < 6) return 0;
    final common = a.intersection(b).length;
    return common / (a.length + b.length - common);
  }
  static Future<int>? _running;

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
    const limit = Duration(seconds: 30);
    final res = await (await client.getUrl(uri).timeout(limit)).close().timeout(limit);
    if (res.statusCode != 200) throw Exception('خطای سرور: ${res.statusCode}');
    return res.transform(utf8.decoder).join().timeout(limit);
  }

  Future<String?> _download(HttpClient client, Uri uri) async {
    try {
      const limit = Duration(seconds: 30);
      final res = await (await client.getUrl(uri).timeout(limit)).close().timeout(limit);
      if (res.statusCode != 200) return null;
      final bytes = await res.fold<List<int>>([], (all, part) => all..addAll(part)).timeout(limit);
      final dir = await DatabaseHelper.instance.imagesDir();
      final file = File('$dir/img_${DateTime.now().microsecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (_) {
      return null; // خبر بدون تصویر هم ثبت می‌شود
    }
  }

  /// خبرهای تازه را ثبت می‌کند و تعدادشان را برمی‌گرداند
  /// اگر دریافتی در جریان باشد، منتظر نتیجه همان می‌ماند
  Future<int> fetch({int days = 7, int? userId}) =>
      _running ??= _tracked(days, userId).whenComplete(() => _running = null);

  Future<int> _tracked(int days, int? userId) async {
    final sp = await SharedPreferences.getInstance();
    final time = dbDateTime(DateTime.now());
    try {
      final n = await _fetch(days, userId);
      await sp.setString('feed_status', 'موفق · $time · $n خبر جدید');
      return n;
    } catch (e) {
      await sp.setString('feed_status', 'ناموفق · $time · $e');
      rethrow;
    }
  }

  Future<int> _fetch(int days, int? userId) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final db = await DatabaseHelper.instance.database;
      final svc = ArticleService();
      final categories = await svc.getCategories();
      final region = await db.query('regions', where: 'name = ?', whereArgs: ['خوی']);
      final sp = await SharedPreferences.getInstance();
      final keywords = split(sp.getString('feed_keywords'));
      if (keywords.isEmpty) keywords.add('خوی');
      final adWords = split(sp.getString('feed_adwords'));
      final channels = split(sp.getString('feed_channels'));
      if (channels.isEmpty) channels.add('$defaultChannel=آذربخش');
      channels.removeWhere((c) => c.startsWith('!')); // منابع خاموش
      final known = <int, Set<String>>{
        for (final r in await db.query('articles',
            columns: ['id', 'content', 'title'], orderBy: 'id DESC', limit: 300))
          r['id'] as int: _words('${r['title']} ${r['content']}')
      };
      final unseen = sp.getStringList('feed_unseen') ?? <String>[];

      var added = 0;
      for (final entry in channels) {
        final channel = entry.split('=').first.replaceAll('@', '').trim();
        final sourceName = entry.contains('=') ? entry.split('=').last.trim() : channel;
        final source = await db.query('sources', where: 'name = ?', whereArgs: [sourceName]);
        final sourceId = source.isNotEmpty
            ? source.first['id'] as int
            : await db.insert('sources', {
                'name': sourceName,
                'source_type': 'telegram',
                'url': 'https://t.me/$channel',
                'is_active': 1,
                'created_at': dbDateTime(DateTime.now()),
                'updated_at': dbDateTime(DateTime.now()),
              });
        int? before;
        for (var page = 0; page < 10; page++) {
          final uri = Uri.parse('$_base/news?days=$days&channel=$channel'
              '&q=${Uri.encodeQueryComponent(keywords.join(','))}'
              '${before == null ? '' : '&before=$before'}');
          final data = jsonDecode(await _get(client, uri)) as Map<String, dynamic>;
          for (final item in data['items'] as List) {
          final url = item['url'] as String;
          final dup = await db.query('articles', where: 'source_url = ?', whereArgs: [url], limit: 1);
          final raw = (item['text'] as String).trim();
          final old = sp.getString('feed_text_$url');
          if (dup.isNotEmpty) {
            // اگر متن در کانال اصلاح شده و کاربر خبر را دست نزده، به‌روز می‌شود
            final row = dup.first;
            if (old != null && old != raw && row['updated_at'] == row['created_at']) {
              final l = raw.split('\n').where((x) => x.trim().isNotEmpty).toList();
              if (l.isNotEmpty) {
                final t = l.first.trim();
                final c = l.length > 1 ? l.skip(1).join('\n') : t;
                await db.update('articles', {
                  'title': t.length > 500 ? t.substring(0, 500) : t,
                  'content': c,
                  'summary': c.length > 300 ? '${c.substring(0, 300)}…' : c,
                }, where: 'id = ?', whereArgs: [row['id']]);
                notifyDataChanged();
              }
            }
            await sp.setString('feed_text_$url', raw);
            continue;
          }

          final text = stripEmoji(item['text'] as String);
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

          final ad = AdDetector.reasons(text, extra: adWords, channel: channel);
          final words = _words('$title $body');
          int? sameAs;
          for (final e in known.entries) {
            if (similarity(words, e.value) >= 0.6) {
              sameAs = e.key;
              break;
            }
          }
          final notes = [
            if (ad.isNotEmpty) 'تشخیص خودکار تبلیغ: ${ad.join('، ')}',
            if (sameAs != null) 'احتمالاً تکراریِ خبر شماره $sameAs',
          ];
          final images = <String>[];
          for (final p in (item['photos'] as List).take(4)) {
            final path = await _download(client, Uri.parse('$_base/img?u=${Uri.encodeQueryComponent(p as String)}'));
            if (path != null) images.add(path);
          }
          final tags = RegExp(r'#(\S+)').allMatches(text).map((m) => m.group(1)!.replaceAll('_', ' '));

          final id = await svc.addArticle(
            Article(
              title: title.length > 500 ? title.substring(0, 500) : title,
              summary: body.length > 300 ? '${body.substring(0, 300)}…' : body,
              content: body,
              sourceName: sourceName,
              sourceId: sourceId,
              sourceUrl: url,
              publishedAt: DateTime.parse(item['date'] as String).toLocal(),
              categoryId: category.isEmpty ? null : category.first.id,
              geoScope: 'local',
              locationName: 'خوی',
              regionId: region.isEmpty ? null : region.first['id'] as int,
              keywords: {...keywords.where(text.contains), ...tags}.join(','),
              imagePath: images.isEmpty ? null : images.join('|'),
              // تبلیغ‌ها «رد شده» ثبت می‌شوند و در پایش‌نامه نمی‌آیند مگر دستی تأیید شوند
              status: notes.isEmpty ? 'approved' : 'rejected',
              additionalNotes: notes.isEmpty ? null : notes.join(' | '),
            ),
            userId: userId,
          );
          added++;
          known[id] = words;
          unseen.insert(0, '$id');
          await sp.setString('feed_text_$url', raw);
          await sp.setStringList('feed_unseen', unseen.take(200).toList());
          }
          before = data['next'] as int?;
          if (before == null) break;
        }
      }
      return added;
    } finally {
      client.close();
    }
  }
}
