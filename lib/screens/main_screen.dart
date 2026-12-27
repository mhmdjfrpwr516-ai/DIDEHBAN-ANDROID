/// screens/main_screen.dart
/// صفحه اصلی با ناوبری پایین - متناظر MainWindow نسخه ویندوز
/// زبانه‌ها: داشبورد، اخبار، پایش‌نامه، بیشتر (بقیه ماژول‌ها در «بیشتر»)

import 'force_password_dialog.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../core/app_state.dart';
import '../services/feed_service.dart';
import 'feed_screen.dart';
import '../core/constants.dart';
import 'dashboard_screen.dart';
import 'articles_list_screen.dart';
import 'report_generator_screen.dart';
import 'more_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 2; // برنامه روی خبرهای آنلاین باز می‌شود
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) forcePasswordChange(context);
      _autoFetch();
    });
    // هر ۵ دقیقه تا وقتی برنامه باز است
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => _autoFetch());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _autoFetch() async {
    if (!mounted || !AppState.instance.canEditArticles) return;
    try {
      final n = await FeedService().fetch(userId: AppState.instance.currentUser?.id);
      if (mounted && n > 0) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$n خبر جدید دریافت شد.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('اتصال به خبرهای آنلاین برقرار نشد.')));
      }
    }
  }

  final _tabs = const [
    DashboardScreen(),
    ArticlesListScreen(),
    FeedScreen(),
    ReportGeneratorScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // همه بخش‌ها از منوی کناری هم در دسترس‌اند
      drawer: const Drawer(child: SafeArea(child: MoreScreen())),
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset("assets/images/logo_dideban.png",
                height: 34, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Text(
              _tabTitle(_index),
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(AppColors.white),
              ),
            ),
          ],
        ),
      ),
      // IndexedStack تا وضعیت صفحات حفظ شود
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        selectedFontSize: 11.5,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontFamily: 'Vazirmatn'),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Vazirmatn'),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: "داشبورد"),
          BottomNavigationBarItem(
              icon: Icon(Icons.article_outlined),
              activeIcon: Icon(Icons.article),
              label: "اخبار"),
          BottomNavigationBarItem(
              icon: Icon(Icons.cloud_outlined),
              activeIcon: Icon(Icons.cloud),
              label: "آنلاین"),
          BottomNavigationBarItem(
              icon: Icon(Icons.picture_as_pdf_outlined),
              activeIcon: Icon(Icons.picture_as_pdf),
              label: "پایش‌نامه"),
          BottomNavigationBarItem(
              icon: Icon(Icons.apps_outlined),
              activeIcon: Icon(Icons.apps),
              label: "بیشتر"),
        ],
      ),
    );
  }

  String _tabTitle(int i) {
    switch (i) {
      case 0:
        return "داشبورد پایش";
      case 1:
        return "مدیریت اخبار";
      case 2:
        return "خبرهای آنلاین";
      case 3:
        return "تولید پایش‌نامه";
      case 4:
        return "بخش‌های سامانه";
    }
    return AppConstants.appTitle;
  }
}
