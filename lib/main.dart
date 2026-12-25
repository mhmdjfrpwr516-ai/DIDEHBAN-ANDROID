/// main.dart
/// نقطه ورود اپلیکیشن دیده‌بان اندروید

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // قفل جهت عمودی (تجربه موبایل بهتر)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // راست‌چین
  await SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(AppColors.primary),
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const DidebanApp());
}

class DidebanApp extends StatelessWidget {
  const DidebanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // راست‌چین کامل برنامه - متناظر RTL نسخه ویندوز
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: const LoginScreen(),
    );
  }
}
