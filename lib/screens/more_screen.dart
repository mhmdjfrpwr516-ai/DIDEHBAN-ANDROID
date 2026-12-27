/// screens/more_screen.dart
/// منوی بخش‌های سامانه - متناظر منوی اصلی نسخه ویندوز
/// دسترسی به آرشیو، بررسی، تحلیل، مدیریت‌ها، پشتیبان، تنظیمات و درباره ما

import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import 'archive_screen.dart';
import 'feed_screen.dart';
import 'review_screen.dart';
import 'analysis_screen.dart';
import 'sources_screen.dart';
import 'regions_screen.dart';
import 'categories_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';
import 'audit_screen.dart';
import 'settings_screen.dart';
import 'about_screen.dart';
import 'login_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final user = state.currentUser;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // کارت کاربر جاری
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(AppColors.primary),
                    child: Text(
                      (user?.fullName.isNotEmpty == true
                              ? user!.fullName.substring(0, 1)
                              : "د")
                          .toString(),
                      style: const TextStyle(
                          color: Color(AppColors.white),
                          fontFamily: vazir,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? "—",
                          style: const TextStyle(
                              fontFamily: vazir,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                        Text(
                          "${user?.username} | ${userRoles[user?.role] ?? user?.role}",
                          style: const TextStyle(
                              fontFamily: vazir,
                              fontSize: 12,
                              color: Color(AppColors.mediumGray)),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text("خروج"),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _MenuItem(
            icon: Icons.cloud_download_outlined,
            title: "دریافت خودکار خبر",
            subtitle: "دریافت آنلاین خبرهای خوی از ربات",
            onTap: () => _push(context, const FeedScreen()),
          ),
          _MenuItem(
            icon: Icons.search,
            title: "آرشیو و جست‌وجوی پیشرفته",
            subtitle: "فیلتر ترکیبی کلیدواژه، دسته، منطقه، تاریخ و وضعیت",
            onTap: () => _push(context, const ArchiveScreen()),
          ),
          _MenuItem(
            icon: Icons.fact_check,
            title: "بررسی و تأیید اخبار",
            subtitle: "تأیید یا رد اخبار در انتظار بررسی با نظر کارشناس",
            onTap: () => _push(context, const ReviewScreen()),
          ),
          _MenuItem(
            icon: Icons.insights,
            title: "تحلیل آماری",
            subtitle: "کلیدواژه‌های پرتکرار، روند زمانی، اخبار مشابه و منابع",
            onTap: () => _push(context, const AnalysisScreen()),
          ),
          _MenuItem(
            icon: Icons.source_outlined,
            title: "مدیریت منابع خبری",
            subtitle: "وب‌سایت‌ها، خبرگزاری‌ها و پیام‌رسان‌ها با لوگو",
            onTap: () => _push(context, const SourcesScreen()),
          ),
          _MenuItem(
            icon: Icons.map_outlined,
            title: "مدیریت مناطق",
            subtitle: "خوی، شهرستان‌های آذربایجان غربی و سایر مناطق",
            onTap: () => _push(context, const RegionsScreen()),
          ),
          _MenuItem(
            icon: Icons.category_outlined,
            title: "مدیریت دسته‌بندی‌ها",
            subtitle: "افزودن، ویرایش و حذف دسته‌بندی‌های خبری",
            onTap: () => _push(context, const CategoriesScreen()),
          ),
          if (state.isAdmin)
            _MenuItem(
              icon: Icons.manage_accounts,
              title: "مدیریت کاربران",
              subtitle: "کاربران، نقش‌ها و بازنشانی گذرواژه",
              onTap: () => _push(context, const UsersScreen()),
            ),
          _MenuItem(
            icon: Icons.backup_outlined,
            title: "پشتیبان‌گیری و بازیابی",
            subtitle: "پشتیبان کامل اطلاعات، تصاویر و لوگوها",
            onTap: () => _push(context, const BackupScreen()),
          ),
          if (state.isAdmin)
            _MenuItem(
              icon: Icons.history,
              title: "سابقه عملیات (حسابرسی)",
              subtitle: "گزارش ثبت رویدادها و تغییرات سامانه",
              onTap: () => _push(context, const AuditScreen()),
            ),
          _MenuItem(
            icon: Icons.settings_outlined,
            title: "تنظیمات",
            subtitle: "مشخصات پایش‌نامه، لوگوها، ظاهر برنامه",
            onTap: () => _push(context, const SettingsScreen()),
          ),
          _MenuItem(
            icon: Icons.info_outline,
            title: "درباره ما",
            subtitle: "معرفی نرم‌افزار، سازنده و اطلاعات نسخه",
            onTap: () => _push(context, const AboutScreen()),
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("خروج از حساب"),
        content: const Text("آیا از خروج از حساب کاربری مطمئن هستید؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("انصراف"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("خروج"),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      AppState.instance.setUser(null);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(AppColors.primary).withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(AppColors.primary), size: 22),
        ),
        title: Text(title,
            style: const TextStyle(fontFamily: vazir, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontFamily: vazir)),
        trailing: const Icon(Icons.chevron_left, color: Color(AppColors.mediumGray)),
      ),
    );
  }
}
