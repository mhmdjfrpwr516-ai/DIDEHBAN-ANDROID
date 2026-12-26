import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../services/auth_service.dart';

/// تغییر اجباری گذرواژه پیش‌فرض در نخستین ورود
Future<void> forcePasswordChange(BuildContext context) async {
  final user = AppState.instance.currentUser;
  if (user == null || !user.mustChangePassword) return;
  final first = TextEditingController();
  final second = TextEditingController();
  String? error;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('گذرواژه جدید تعیین کنید'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: first,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'گذرواژه جدید')),
              const SizedBox(height: 8),
              TextField(
                  controller: second,
                  obscureText: true,
                  decoration: InputDecoration(
                      labelText: 'تکرار گذرواژه', errorText: error)),
            ]),
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                final p = first.text;
                if (p.length < 8 || p == AppConstants.defaultPassword) {
                  setD(() => error = 'حداقل ۸ نویسه و متفاوت با پیش‌فرض');
                  return;
                }
                if (p != second.text) {
                  setD(() => error = 'دو گذرواژه یکسان نیستند');
                  return;
                }
                final svc = AuthService();
                await svc.changePassword(user.id!, p);
                AppState.instance
                    .setUser(await svc.getUserByUsername(user.username));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    ),
  );
}
