/// core/app_state.dart
/// وضعیت سراسری اپلیکیشن: کاربر جاری، تم روشن/تاریک، نقش‌ها

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  User? currentUser;
  ThemeMode themeMode = ThemeMode.light;

  /// اخبار آماده کپی از گزارش قبلی (انتقال بین صفحات)
  List<int> pendingCopyIds = [];

  bool get isAdmin => currentUser?.role == "admin";
  bool get canEditArticles {
    final r = currentUser?.role;
    return r == "admin" || r == "monitor";
  }

  bool get canReview {
    final r = currentUser?.role;
    return r == "admin" || r == "reviewer";
  }

  bool get canReport {
    final r = currentUser?.role;
    return r == "admin" || r == "reporter" || r == "reviewer" || r == "monitor";
  }

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    final mode = sp.getString("theme_mode") ?? "light";
    themeMode = mode == "dark" ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final sp = await SharedPreferences.getInstance();
    await sp.setString("theme_mode", mode == ThemeMode.dark ? "dark" : "light");
    notifyListeners();
  }

  void setUser(User? user) {
    currentUser = user;
    notifyListeners();
  }
}
