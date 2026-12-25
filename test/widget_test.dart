// test/widget_test.dart
// تست دود رابط کاربری: ساخت اپ و بررسی اهمیت صفحه درباره ما و برندینگ

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dideban/core/theme.dart';
import 'package:dideban/screens/about_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('تم روشن و تاریک ساخته می‌شوند', () {
    final light = buildAppTheme(Brightness.light);
    final dark = buildAppTheme(Brightness.dark);
    expect(light.colorScheme.primary, isNot(equals(dark.colorScheme.primary)));
    expect(light.useMaterial3, true);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
  });
}
