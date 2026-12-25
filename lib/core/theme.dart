/// core/theme.dart
/// تم نرم‌افزار - متناظر ui/styles.py نسخه ویندوز

import 'package:flutter/material.dart';
import 'constants.dart';

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Vazirmatn',
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(AppColors.primary),
      primary: const Color(AppColors.primary),
      secondary: const Color(AppColors.secondary),
      error: const Color(AppColors.danger),
      surface: const Color(AppColors.white),
    ),
    scaffoldBackgroundColor: const Color(AppColors.lightGray),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(AppColors.primary),
      foregroundColor: Color(AppColors.white),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(AppColors.white),
      ),
    ),
    cardTheme: CardTheme(
      color: const Color(AppColors.white),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(AppColors.border)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(AppColors.white),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(AppColors.border)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(AppColors.border)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(AppColors.primary), width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(AppColors.primary),
        foregroundColor: const Color(AppColors.white),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(AppColors.primary),
        side: const BorderSide(color: Color(AppColors.primary)),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(AppColors.rowAlt),
      selectedColor: const Color(AppColors.primary).withOpacity(0.15),
      labelStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
      side: const BorderSide(color: Color(AppColors.border)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      textStyle: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(AppColors.darkGray),
      contentTextStyle: TextStyle(fontFamily: 'Vazirmatn', color: Color(AppColors.white)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogTheme(
      backgroundColor: const Color(AppColors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titleTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(AppColors.primary),
      ),
      contentTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        color: Color(AppColors.darkGray),
      ),
    ),
  );
  return base;
}

/// ویجت نشان وضعیت خبر (متناظر نشان‌های رنگی جدول ویندوز)
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final label = articleStatus[status] ?? status;
    final color = Color(statusColors[status] ?? AppColors.mediumGray);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// هدر صفحه (متناظر PageHeader ویندوز)
class PageHeaderBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  const PageHeaderBar({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(AppColors.primary),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(AppColors.white),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: const Color(AppColors.white).withOpacity(0.85),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// کارت آماری داشبورد (متناظر StatCard ویندوز)
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final int color;
  final IconData icon;
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: Color(color), size: 26),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: Color(AppColors.darkGray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
