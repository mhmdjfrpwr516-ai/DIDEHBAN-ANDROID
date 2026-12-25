/// screens/settings_screen.dart
/// تنظیمات - متناظر ui/settings/settings_view.py
/// پروفایل کاربر، مدیریت دسته‌بندی‌ها، تغییر گذرواژه، پشتیبان‌گیری دیتابیس، درباره

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/database.dart';
import '../core/jalali.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  final ArticleService _articleSvc = ArticleService();
  final AuthService _authSvc = AuthService();

  String _username = "admin";
  String _fullName = "مدیر سامانه";
  List<Category> _categories = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final cats = await _articleSvc.getCategories();
    if (!mounted) return;
    setState(() {
      _username = sp.getString("username") ?? "admin";
      _fullName = sp.getString("full_name") ?? "مدیر سامانه";
      _categories = cats;
    });
  }

  Future<void> _addCategory() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("دسته‌بندی جدید", textDirection: TextDirection.rtl),
        content: TextField(
          controller: ctrl,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(hintText: "نام دسته‌بندی"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("انصراف"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text("افزودن"),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      try {
        await _articleSvc.addCategory(name);
        _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("دسته‌بندی «$name» افزوده شد.",
                  textDirection: TextDirection.rtl),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("خطا: $e", textDirection: TextDirection.rtl),
              backgroundColor: const Color(AppColors.danger),
            ),
          );
        }
      }
    }
  }

  Future<void> _changePassword() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("تغییر گذرواژه", textDirection: TextDirection.rtl),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldCtrl,
              obscureText: true,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(labelText: "گذرواژه فعلی"),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newCtrl,
              obscureText: true,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(labelText: "گذرواژه جدید (حداقل ۶ کاراکتر)"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("انصراف"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("تغییر"),
          ),
        ],
      ),
    );
    if (ok == true) {
      if (newCtrl.text.length < 6) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("گذرواژه جدید باید حداقل ۶ کاراکتر باشد.",
                  textDirection: TextDirection.rtl),
            ),
          );
        }
        return;
      }
      // بررسی گذرواژه فعلی
      final user = await _authSvc.authenticate(_username, oldCtrl.text);
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("گذرواژه فعلی اشتباه است.", textDirection: TextDirection.rtl),
            ),
          );
        }
        return;
      }
      final sp = await SharedPreferences.getInstance();
      await _authSvc.changePassword(user.id ?? 1, newCtrl.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("گذرواژه با موفقیت تغییر کرد.", textDirection: TextDirection.rtl),
          ),
        );
      }
    }
  }

  /// پشتیبان‌گیری: کپی فایل دیتابیس + اشتراک‌گذاری - متناظر backup_service
  Future<void> _backupDatabase() async {
    try {
      final dbPath = await DatabaseHelper.instance.dbPath();
      if (File(dbPath).existsSync()) {
        await Share.shareXFiles([XFile(dbPath)],
            text: "پشتیبان پایگاه‌داده دیده‌بان - ${jalaliStr(DateTime.now())}");
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("فایل دیتابیس یافت نشد.", textDirection: TextDirection.rtl),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("خطا در پشتیبان‌گیری: $e", textDirection: TextDirection.rtl)),
        );
      }
    }
  }

  Future<void> _logout() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool("logged_in", false);
    if (!mounted) return;
    // بازگشت به صفحه ورود و حذف همه صفحات قبلی
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // پروفایل کاربر - متناظر identity tab
        _sectionTitle("پروفایل کاربر"),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(AppColors.primary),
                  child: Text(
                    _fullName.isNotEmpty ? _fullName[0] : "?",
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Color(AppColors.white),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _fullName,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "$_username | مدیر سامانه",
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          color: Color(AppColors.mediumGray),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _changePassword,
                  child: const Text("تغییر گذرواژه", textDirection: TextDirection.rtl),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // مدیریت دسته‌بندی‌ها - متناظر ui/categories
        _sectionTitle("مدیریت دسته‌بندی‌ها"),
        Card(
          child: Column(
            children: [
              ..._categories.map((c) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_outlined,
                        color: Color(AppColors.secondary), size: 20),
                    title: Text(
                      c.name,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                    ),
                  )),
              Padding(
                padding: const EdgeInsets.all(10),
                child: OutlinedButton.icon(
                  onPressed: _addCategory,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text("افزودن دسته‌بندی", textDirection: TextDirection.rtl),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // پشتیبان‌گیری و داده‌ها - متناظر ui/backup
        _sectionTitle("داده‌ها و پشتیبان‌گیری"),
        Card(
          child: Column(
            children: [
              ListTile(
                dense: true,
                leading: const Icon(Icons.backup_outlined, color: Color(AppColors.primary)),
                title: const Text(
                  "پشتیبان‌گیری پایگاه‌داده (اشتراک‌گذاری فایل)",
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                ),
                subtitle: const Text(
                  "کپی از کل داده‌ها برای انتقال به رایانه یا نگهداری",
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11),
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: _backupDatabase,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // درباره - متناظر تب درباره نسخه ویندوز
        _sectionTitle("درباره برنامه"),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Image.asset("assets/images/logo_dideban.png",
                        width: 90, fit: BoxFit.contain),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  AppConstants.appTitle,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(AppColors.primary),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "نسخه ${AppConstants.appVersion} (اندروید)",
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: Color(AppColors.mediumGray),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${AppConstants.appOrganization} | کاملاً آفلاین با پایگاه‌داده SQLite",
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: Color(AppColors.darkGray),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // خروج از حساب
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text(
              "خروج از حساب کاربری",
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppColors.danger),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(AppColors.primary),
          ),
        ),
      );
}
