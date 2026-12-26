/// core/theme.dart
/// تم نرم‌افزار - متناظر ui/styles.py نسخه ویندوز
/// پشتیبانی از حالت روشن و تاریک (مأموریت بخش ۷)

import 'package:flutter/material.dart';
import 'constants.dart';

const String vazir = 'Vazirmatn';

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = isDark
      ? ColorScheme.dark(
          primary: const Color(0xFF7BB4C7), // فیروزه‌ای روشن برای تباین
          secondary: const Color(AppColors.accent),
          error: const Color(AppColors.danger),
          surface: const Color(0xFF16202C),
          onPrimary: const Color(AppColors.white),
          onSurface: const Color(0xFFE8EDF2),
        )
      : ColorScheme.light(
          primary: const Color(AppColors.primary),
          secondary: const Color(AppColors.secondary),
          error: const Color(AppColors.danger),
          surface: const Color(AppColors.white),
        );

  final cardColor = isDark ? const Color(0xFF1C2836) : const Color(AppColors.white);
  final scaffoldBg = isDark ? const Color(0xFF101820) : const Color(AppColors.lightGray);
  final borderColor = isDark ? const Color(0xFF2A3846) : const Color(AppColors.border);
  final textMain = isDark ? const Color(0xFFE8EDF2) : const Color(AppColors.darkGray);
  final inputFill = isDark ? const Color(0xFF1C2836) : const Color(AppColors.white);

  return ThemeData(
    useMaterial3: true,
    fontFamily: vazir,
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: scaffoldBg,
    appBarTheme: AppBarTheme(
      backgroundColor:
          isDark ? const Color(0xFF16202C) : const Color(AppColors.primary),
      foregroundColor: const Color(AppColors.white),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: const TextStyle(
        fontFamily: vazir,
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(AppColors.white),
      ),
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelStyle: TextStyle(fontFamily: vazir, fontSize: 13, color: textMain),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark
            ? const Color(AppColors.secondary)
            : const Color(AppColors.primary),
        foregroundColor: const Color(AppColors.white),
        textStyle: const TextStyle(
          fontFamily: vazir,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary),
        textStyle: const TextStyle(
          fontFamily: vazir,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontFamily: vazir, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: isDark ? const Color(0xFF1C2836) : const Color(AppColors.rowAlt),
      selectedColor: scheme.primary.withOpacity(0.2),
      labelStyle: TextStyle(fontFamily: vazir, fontSize: 12, color: textMain),
      side: BorderSide(color: borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: TextStyle(fontFamily: vazir, fontSize: 13, color: textMain),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isDark ? const Color(0xFF286F82) : const Color(AppColors.darkGray),
      contentTextStyle: const TextStyle(fontFamily: vazir, color: Color(AppColors.white)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titleTextStyle: TextStyle(
        fontFamily: vazir,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: isDark ? const Color(0xFF7BB4C7) : const Color(AppColors.primary),
      ),
      contentTextStyle: TextStyle(
        fontFamily: vazir,
        fontSize: 13.5,
        color: textMain,
      ),
    ),
    dividerTheme: DividerThemeData(color: borderColor, thickness: 0.7),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
      titleTextStyle: TextStyle(fontFamily: vazir, fontSize: 14, color: textMain),
      subtitleTextStyle: TextStyle(
          fontFamily: vazir, fontSize: 12, color: textMain.withOpacity(0.75)),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: cardColor,
      selectedItemColor: scheme.primary,
      unselectedItemColor: isDark ? const Color(0xFF7A8A99) : const Color(AppColors.mediumGray),
    ),
  );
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
          fontFamily: vazir,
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
              fontFamily: vazir,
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
                fontFamily: vazir,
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
                    fontFamily: vazir,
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
              style: TextStyle(
                fontFamily: vazir,
                fontSize: 12,
                color: Theme.of(context).textTheme.bodySmall?.color ??
                    const Color(AppColors.darkGray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
