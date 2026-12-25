/// main.dart
/// نقطه ورود اپلیکیشن دیده‌بان اندروید
/// پشتیبانی از حالت روشن/تاریک و نشست کاربر

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/app_state.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // قفل جهت عمودی (تجربه موبایل بهتر)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // راست‌چین
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(AppColors.primary),
      statusBarIconBrightness: Brightness.light,
    ),
  );
  await AppState.instance.load();
  runApp(const DidebanApp());
}

class DidebanApp extends StatelessWidget {
  const DidebanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        return MaterialApp(
          title: AppConstants.appTitle,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: state.themeMode,
          // راست‌چین کامل برنامه - متناظر RTL نسخه ویندوز
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            );
          },
          // ورود خودکار در صورت نشست فعال (عملکرد آفلاین)
          home: state.currentUser != null
              ? const MainScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}
