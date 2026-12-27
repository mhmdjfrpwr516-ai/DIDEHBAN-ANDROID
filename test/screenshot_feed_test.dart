/// اسکرین‌شات بخش «دریافت خودکار خبر» — فقط با اجرای محلی:
///   SCREENSHOT=1 flutter test --update-goldens test/screenshot_feed_test.dart
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dideban/core/app_state.dart';
import 'package:dideban/core/theme.dart';
import 'package:dideban/models/models.dart';
import 'package:dideban/screens/feed_screen.dart';

Future<void> _loadVazirmatn() async {
  for (final f in [
    'assets/fonts/Vazirmatn-Regular.ttf',
    'assets/fonts/Vazirmatn-Bold.ttf',
    'assets/fonts/Vazirmatn-Medium.ttf',
  ]) {
    final loader = FontLoader('Vazirmatn')..addFont(rootBundle.load(f));
    await loader.load();
  }
}

void main() {
  testWidgets('screenshot feed screen', (tester) async {
    if (Platform.environment['SCREENSHOT'] != '1') {
      throw Skip('فقط برای تولید اسکرین‌شات محلی');
    }
    await _loadVazirmatn();

    AppState.instance.setUser(User(
      id: 1,
      username: 'admin',
      fullName: 'مدیر سیستم',
      role: 'admin',
    ));

    // ابعاد گوشی اندروید معمولی (منطقی ۷۲۰×۱۶۰۰ با DPR ۲)
    tester.view.physicalSize = const Size(1440, 3200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        home: FeedScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await expectLater(
      find.byType(FeedScreen),
      matchesGoldenFile('goldens/feed_screen.png'),
    );
  });
}
