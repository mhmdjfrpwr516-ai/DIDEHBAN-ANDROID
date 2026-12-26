/// screens/main_screen.dart
/// صفحه اصلی با ناوبری پایین - متناظر MainWindow نسخه ویندوز
/// زبانه‌ها: داشبورد، اخبار، پایش‌نامه، بیشتر (بقیه ماژول‌ها در «بیشتر»)

import 'force_password_dialog.dart';
import 'package:flutter/material.dart';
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
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) forcePasswordChange(context);
    });
  }

  final _tabs = const [
    DashboardScreen(),
    ArticlesListScreen(),
    ReportGeneratorScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        return "تولید پایش‌نامه";
      case 3:
        return "بخش‌های سامانه";
    }
    return AppConstants.appTitle;
  }
}
