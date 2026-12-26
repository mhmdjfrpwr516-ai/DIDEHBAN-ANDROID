/// screens/login_screen.dart
/// صفحه ورود - متناظر ui/login_window.py نسخه ویندوز
/// ورود پیش‌فرض: admin / Admin@123

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/audit_service.dart';
import '../services/auth_service.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _audit = AuditService();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  Future<void> _checkAutoLogin() async {
    final sp = await SharedPreferences.getInstance();
    await AuthService().seedIfNeeded();
    if (sp.getBool("logged_in") == true && sp.getString("last_user") != null) {
      // بازسازی نشست کاربر برای ورود خودکار آفلاین
      final user =
          await AuthService().getUserByUsername(sp.getString("last_user")!);
      if (user != null && user.isActive && mounted) {
        AppState.instance.setUser(user);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final svc = AuthService();
      final user =
          await svc.authenticate(_usernameCtrl.text, _passwordCtrl.text);
      if (user == null) {
        setState(() {
          _error = "نام کاربری یا گذرواژه اشتباه است.";
          _loading = false;
        });
        return;
      }
      final sp = await SharedPreferences.getInstance();
      await sp.setBool("logged_in", true);
      await sp.setString("last_user", user.username);
      await sp.setString("username", user.username);
      await sp.setString("full_name", user.fullName);
      await sp.setInt("user_id", user.id ?? 1);
      AppState.instance.setUser(user);
      await _audit.log(
          userId: user.id,
          username: user.username,
          action: "login",
          entityType: "session",
          description: "ورود به سامانه");
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      setState(() {
        _error = "خطا در ورود: ${e.toString().replaceFirst('Exception: ', '')}";
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppColors.primary),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // لوگو - متناظر لوگوی نسخه ویندوز
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Image.asset(
                  "assets/images/logo_dideban.png",
                  width: 180,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                AppConstants.appTitle,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: Color(AppColors.white),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              // فرم ورود
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(AppColors.white),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "ورود به سامانه",
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _usernameCtrl,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        decoration: const InputDecoration(
                          labelText: "نام کاربری",
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? "نام کاربری الزامی است." : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        decoration: InputDecoration(
                          labelText: "گذرواژه",
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                                _obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? "گذرواژه الزامی است." : null,
                        onFieldSubmitted: (_) => _login(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(AppColors.danger).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(AppColors.danger).withOpacity(0.4)),
                          ),
                          child: Text(
                            _error!,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Color(AppColors.danger),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : ElevatedButton(
                              onPressed: _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(AppColors.accent),
                                padding: const EdgeInsets.symmetric(vertical: 13),
                              ),
                              child: const Text(
                                "ورود به سامانه",
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                      const SizedBox(height: 10),
                      const Text(
                        "ورود پیش‌فرض: admin / Admin@123",
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(AppColors.mediumGray),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "${AppConstants.appOrganization} | نسخه ${toLatin(AppConstants.appVersion)}",
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String toLatin(String s) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    String out = s;
    for (int i = 0; i < fa.length; i++) out = out.replaceAll(fa[i], en[i]);
    return out;
  }
}
