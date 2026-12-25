/// screens/about_screen.dart
/// صفحه «درباره ما» - معرفی نرم‌افزار، اهداف، امکانات، سازنده و نسخه
/// نام سازنده: محمد جعفرپور (بدون هرگونه اشاره به برند دیگر)

import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("درباره ما")),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 8),
              // لوگو و نام
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: const Color(AppColors.primary),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Image.asset("assets/images/logo_dideban.png",
                        height: 90, fit: BoxFit.contain),
                    const SizedBox(height: 12),
                    const Text(
                      AppConstants.appName,
                      style: TextStyle(
                        fontFamily: vazir,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(AppColors.white),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppConstants.appTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: vazir,
                        fontSize: 12,
                        color: const Color(AppColors.white).withOpacity(0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _section(
                title: "معرفی نرم‌افزار",
                body:
                    "نرم‌افزار دیده‌بان پایش با هدف مدیریت، سامان‌دهی، بررسی و تحلیل اطلاعات خبری و تهیه گزارش‌های منظم پایش خبری طراحی و توسعه یافته است.\n\n"
                    "این نرم‌افزار با تمرکز بر سهولت استفاده، مدیریت اطلاعات، دسته‌بندی اخبار و تولید گزارش‌های حرفه‌ای توسعه داده شده است.\n\n"
                    "طراحی و توسعه نرم‌افزار: ${AppConstants.developerName}",
              ),
              _section(
                title: "اهداف توسعه",
                body:
                    "۱. ایجاد پایگاه اطلاعات خبری منظم و طبقه‌بندی‌شده برای شهرستان خوی و مناطق اطراف؛\n"
                    "۲. گردش‌کار شفاف ثبت، بررسی و تأیید اخبار توسط کارشناسان؛\n"
                    "۳. تولید خودکار پایش‌نامه‌های رسمی PDF با قالب سازمانی یکسان؛\n"
                    "۴. تحلیل آماری آفلاین اخبار بدون نیاز به اینترنت؛\n"
                    "۵. حفظ محرمانگی کامل اطلاعات روی دستگاه کاربر.",
              ),
              _section(
                title: "امکانات اصلی",
                body:
                    "• ثبت، ویرایش و حذف اخبار با تصویر، منبع، منطقه و کلیدواژه\n"
                    "• آرشیو و جست‌وجوی پیشرفته در متن کامل اخبار\n"
                    "• گردش‌کار بررسی و تأیید اخبار با نظر کارشناس\n"
                    "• مدیریت منابع خبری، مناطق و دسته‌بندی‌ها\n"
                    "• تولید پایش‌نامه PDF مطابق قالب سازمانی ویندوز\n"
                    "• داشبورد آماری، نمودارها و تحلیل کلیدواژه‌ها\n"
                    "• پشتیبان‌گیری و بازیابی کامل اطلاعات\n"
                    "• مدیریت کاربران با نقش‌های سازمانی و سابقه عملیات",
              ),
              _section(
                title: "اطلاعات نسخه",
                body:
                    "نسخه نرم‌افزار: ${AppConstants.appVersion}\n"
                    "پلتفرم: Android\n"
                    "نوع انتشار: نسخه پایدار",
              ),
              _section(
                title: "حقوق نرم‌افزار",
                body:
                    "کلیه حقوق مادی و معنوی این نرم‌افزار متعلق به واحد پایش اخبار شهرستان خوی است.\n"
                    "طراحی و توسعه: ${AppConstants.developerName}\n"
                    "این برنامه به‌صورت کاملاً آفلاین کار می‌کند و هیچ داده‌ای به سرور خارجی ارسال نمی‌شود.",
              ),
              const SizedBox(height: 8),
              Text(
                "© ${AppConstants.appOrganization}",
                style: const TextStyle(
                  fontFamily: vazir,
                  fontSize: 12,
                  color: Color(AppColors.mediumGray),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required String title, required String body}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  color: const Color(AppColors.accent),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: vazir,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(AppColors.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: vazir,
                fontSize: 13,
                height: 1.9,
                color: Color(AppColors.darkGray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
