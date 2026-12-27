/// screens/feed_screen.dart - وضعیت، خبرهای جدید و تنظیمات دریافت
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_state.dart';
import '../core/data_bus.dart';
import '../core/database.dart';
import '../core/guard.dart';
import '../services/feed_service.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<String> _sources = [];
  Set<String> _unseen = {};
  final _keywords = TextEditingController();
  final _adWords = TextEditingController();
  List<Map<String, Object?>> _new = [];
  String _status = 'هنوز دریافتی انجام نشده است.';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    dataRevision.addListener(_load);
    _load(fields: true);
  }

  @override
  void dispose() {
    dataRevision.removeListener(_load);
    _keywords.dispose();
    _adWords.dispose();
    super.dispose();
  }

  Future<void> _load({bool fields = false}) async {
    final sp = await SharedPreferences.getInstance();
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('articles',
        where: "is_active = 1 AND source_url LIKE 'https://t.me/%'",
        orderBy: 'published_at DESC',
        limit: 100);
    if (!mounted) return;
    setState(() {
      _new = rows;
      _unseen = (sp.getStringList('feed_unseen') ?? []).toSet();
      _status = sp.getString('feed_status') ?? _status;
      if (fields) {
        final saved = FeedService.split(sp.getString('feed_channels'));
        _sources = saved.isEmpty ? ['${FeedService.defaultChannel}=آذربخش'] : saved;
        _keywords.text = sp.getString('feed_keywords') ?? 'خوی';
        _adWords.text = sp.getString('feed_adwords') ?? '';
      }
    });
  }

  Future<void> _fetch() async {
    if (!allow(context, AppState.instance.canEditArticles)) return;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('feed_channels', _sources.join('\n'));
    await sp.setString('feed_keywords', _keywords.text);
    await sp.setString('feed_adwords', _adWords.text);
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      await FeedService().fetch(userId: AppState.instance.currentUser?.id);
    } catch (_) {
      // دلیل خطا در وضعیت نمایش داده می‌شود
    }
    await _load();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _open(Map<String, Object?> row) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('${row['title']}'),
          content: SingleChildScrollView(
              child: Text('${row['content']}\n\n${row['additional_notes'] ?? ''}')),
        ),
      ),
    );
    final sp = await SharedPreferences.getInstance();
    final ids = sp.getStringList('feed_unseen') ?? [];
    ids.remove('${row['id']}');
    await sp.setStringList('feed_unseen', ids);
    await _load();
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
            controller: c,
            minLines: 1,
            maxLines: 5,
            decoration: InputDecoration(labelText: label)),
      );

  Future<void> _saveSources(List<String> list) async {
    setState(() => _sources = list);
    final sp = await SharedPreferences.getInstance();
    await sp.setString('feed_channels', list.join('\n'));
  }

  Future<void> _addSource() async {
    final name = TextEditingController();
    final id = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('افزودن منبع'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _field(name, 'نام منبع'),
              _field(id, 'لینک یا آیدی کانال تلگرام'),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('افزودن')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    // لینک کامل یا @آیدی هم پذیرفته می‌شود
    final channel = id.text
        .trim()
        .replaceAll(RegExp(r'^(https?://)?t\.me/(s/)?|^@|/.*$'), '');
    if (!RegExp(r'^\w{4,32}$').hasMatch(channel)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('آیدی کانال درست نیست.')));
      return;
    }
    final title = name.text.trim().replaceAll(RegExp(r'[=,،\n]'), ' ');
    await _saveSources([..._sources, '$channel=${title.isEmpty ? channel : title}']);
  }

  Widget _sourceTile(int i) {
    final entry = _sources[i];
    final off = entry.startsWith('!');
    final clean = off ? entry.substring(1) : entry;
    return Card(
      child: ListTile(
        leading: Switch(
          value: !off,
          onChanged: (on) => _saveSources([..._sources]..[i] = on ? clean : '!$clean'),
        ),
        title: Text(clean.split('=').last),
        subtitle: Text('@${clean.split('=').first}', textDirection: TextDirection.ltr),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () => _saveSources([..._sources]..removeAt(i)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Column(children: [
          const TabBar(
            labelColor: Colors.blue,
            tabs: [Tab(text: 'خبرهای آنلاین'), Tab(text: 'منابع و تنظیمات')],
          ),
          Expanded(
            child: TabBarView(children: [
              ListView(padding: const EdgeInsets.all(12), children: [
                ElevatedButton.icon(
                  onPressed: _loading ? null : _fetch,
                  icon: const Icon(Icons.refresh),
                  label: Text(_loading ? 'در حال دریافت…' : 'به‌روزرسانی'),
                ),
                const SizedBox(height: 6),
                Text('آخرین دریافت: $_status', style: const TextStyle(fontSize: 12)),
                for (final r in _new)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        _unseen.contains('${r['id']}') ? Icons.fiber_new : Icons.article_outlined,
                        color: _unseen.contains('${r['id']}') ? Colors.red : Colors.grey,
                      ),
                      title: Text('${r['title']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          '${r['source_name']}${r['status'] == 'rejected' ? ' · ردشده' : ''}'),
                      onTap: () => _open(r),
                    ),
                  ),
              ]),
              ListView(padding: const EdgeInsets.all(12), children: [
                for (var i = 0; i < _sources.length; i++) _sourceTile(i),
                OutlinedButton.icon(
                  onPressed: _addSource,
                  icon: const Icon(Icons.add),
                  label: const Text('افزودن منبع'),
                ),
                const SizedBox(height: 16),
                _field(_keywords, 'کلیدواژه‌ها (با ویرگول)'),
                _field(_adWords, 'کلمات تبلیغاتی اضافه (با ویرگول)'),
                ElevatedButton(onPressed: _loading ? null : _fetch, child: const Text('ذخیره و دریافت')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
