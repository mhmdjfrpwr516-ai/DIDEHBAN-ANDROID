/// screens/feed_screen.dart - تنظیم و دریافت خودکار خبر
library;

import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/guard.dart';
import '../services/feed_service.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  bool _loading = false;
  String _message = '';

  Future<void> _fetch() async {
    if (!allow(context, AppState.instance.canEditArticles)) return;
    setState(() {
      _loading = true;
      _message = 'در حال دریافت…';
    });
    String result;
    try {
      final n = await FeedService().fetch(userId: AppState.instance.currentUser?.id);
      result = '$n خبر جدید ثبت شد.';
    } catch (e) {
      result = 'دریافت ناموفق بود: $e';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _message = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('دریافت خودکار خبر')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ElevatedButton.icon(
              onPressed: _loading ? null : _fetch,
              icon: const Icon(Icons.cloud_download),
              label: const Text('دریافت دوباره خبرهای ۷ روز اخیر'),
            ),
            const SizedBox(height: 16),
            Text(_message),
          ],
        ),
      ),
    );
  }
}
