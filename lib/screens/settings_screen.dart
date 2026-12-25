/// screens/settings_screen.dart
/// تنظیمات - متناظر ui/settings/settings_view.py ویندوز
/// مشخصات پایش‌نامه (واحد، سربرگ، پابرگ)، انتخاب لوگوها، پرچم ایران،
/// حالت روشن/تاریک، خروجی اکسل اخبار، تغییر گذرواژه و درباره ما

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/audit_service.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import 'about_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  final AuthService _authSvc = AuthService();
  final ReportService _reportSvc = ReportService();
  final AuditService _audit = AuditService();

  Map<String, String> _settings = {};
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _authSvc.getSettings();
    if (!mounted) return;
    setState(() {
      _settings = s;
      _loading = false;
    });
  }

  String _val(String key, String def) {
    final v = _settings[key];
    return (v != null && v.trim().isNotEmpty) ? v : def;
  }

  Future<void> _save(Map<String, String> patch) async {
    try {
      await _authSvc.saveSettings(patch);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "settings_update",
          entityType: "settings",
          description: patch.keys.join("، "));
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("تنظیمات با موفقیت ذخیره شد.")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطا در ذخیره: $e")));
      }
    }
  }

  void _editField(String key, String label, {String? def}) {
    final ctrl = TextEditingController(text: _val(key, def ?? ""));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("ویرایش $label"),
        content: TextField(
          controller: ctrl,
          textDirection: TextDirection.rtl,
          maxLines: 2,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("انصراف")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _save({key: ctrl.text.trim()});
            },
            child: const Text("ذخیره"),
          ),
        ],
      ),
    );
  }

  /// انتخاب لوگو از لوگوهای همراه برنامه یا حذف لوگو
  void _pickLogo(String key, String label) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(label),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              _save({key: ""});
            },
            child: const Text("پیش‌فرض برنامه",
                style: TextStyle(fontFamily: vazir)),
          ),
          for (final name in bundledOrgLogos)
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(ctx);
                _save({key: name});
              },
              child: Row(
                children: [
                  Image.asset("assets/images/$name",
                      width: 44, height: 44, fit: BoxFit.contain),
                  const SizedBox(width: 10),
                  Text(bundledOrgLogoNames[name] ?? name,
                      style: const TextStyle(fontFamily: vazir)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget? _logoPreview(String key) {
    final v = _settings[key] ?? "";
    if (v.isEmpty) return null;
    final name = v.contains("/") ? v.split("/").last : v;
    return Image.asset("assets/images/$name",
        width: 48, height: 48, fit: BoxFit.contain);
  }

  Future<void> _changePassword() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final user = AppState.instance.currentUser;
    if (user == null) return;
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
              decoration: const InputDecoration(labelText: "گذرواژه فعلی"),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: "گذرواژه جدید (حداقل ۶ کاراکتر)"),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text("تغییر")),
        ],
      ),
    );
    if (ok == true) {
      if (newCtrl.text.length < 6) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text("گذرواژه جدید باید حداقل ۶ کاراکتر باشد.")));
        }
        return;
      }
      final check = await _authSvc.authenticate(user.username, oldCtrl.text);
      if (check == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("گذرواژه فعلی اشتباه است.")));
        }
        return;
      }
      await _authSvc.changePassword(user.id!, newCtrl.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("گذرواژه با موفقیت تغییر کرد.")));
      }
    }
  }

  /// خروجی اکسل (CSV) فهرست اخبار
  Future<void> _exportCsv() async {
    try {
      final path = await _reportSvc.exportArticlesCsv();
      await Share.shareXFiles([XFile(path)],
          text: "خروجی اخبار دیده‌بان (فرمت Excel)");
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطا در خروجی: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final user = AppState.instance.currentUser;
    final themeMode = AppState.instance.themeMode;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // پروفایل کاربر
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
                      (user?.fullName.isNotEmpty == true)
                          ? user!.fullName.substring(0, 1)
                          : "د",
                      style: const TextStyle(
                          fontFamily: vazir,
                          color: Color(AppColors.white),
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.fullName ?? "—",
                            style: const TextStyle(
                                fontFamily: vazir,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(AppColors.primary))),
                        const SizedBox(height: 4),
                        Text(
                          "${user?.username ?? "—"} | ${userRoles[user?.role] ?? "—"}",
                          style: const TextStyle(
                              fontFamily: vazir,
                              fontSize: 12,
                              color: Color(AppColors.mediumGray)),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _changePassword,
                    child: const Text("تغییر گذرواژه",
                        textDirection: TextDirection.rtl),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // مشخصات پایش‌نامه - متناظر تنظیمات گزارش ویندوز
          _sectionTitle("مشخصات پایش‌نامه (PDF)"),
          Card(
            child: Column(
              children: [
                _settingsTile(
                  icon: Icons.badge_outlined,
                  title: "نام واحد سازمانی",
                  subtitle: Text(_val("unit_name", "واحد پایش اخبار شهرستان خوی"),
                      style: const TextStyle(fontFamily: vazir, fontSize: 12)),
                  onTap: () =>
                      _editField("unit_name", "نام واحد سازمانی",
                          def: "واحد پایش اخبار شهرستان خوی"),
                ),
                _divider(),
                _settingsTile(
                  icon: Icons.title,
                  title: "عنوان پایش‌نامه",
                  subtitle: Text(_val("report_title", "پایش‌نامه خبری"),
                      style: const TextStyle(fontFamily: vazir, fontSize: 12)),
                  onTap: () => _editField("report_title", "عنوان پایش‌نامه",
                      def: "پایش‌نامه خبری"),
                ),
                _divider(),
                _settingsTile(
                  icon: Icons.subject,
                  title: "متن سربرگ صفحات",
                  subtitle: Text(_val("report_header_text", AppConstants.appTitle),
                      style: const TextStyle(fontFamily: vazir, fontSize: 12)),
                  onTap: () => _editField("report_header_text", "متن سربرگ",
                      def: AppConstants.appTitle),
                ),
                _divider(),
                _settingsTile(
                  icon: Icons.subtitles_outlined,
                  title: "متن پابرگ صفحات",
                  subtitle: Text(_val("report_footer_text", "نرم‌افزار دیده‌بان"),
                      style: const TextStyle(fontFamily: vazir, fontSize: 12)),
                  onTap: () => _editField("report_footer_text", "متن پابرگ",
                      def: "نرم‌افزار دیده‌بان"),
                ),
                _divider(),
                _settingsTile(
                  icon: Icons.flag_outlined,
                  title: "نوار سه‌رنگ پرچم ایران در گزارش‌ها",
                  subtitle: const Text(
                      "نمایش نوار پرچم در جلد، سربرگ و پابرگ",
                      style: TextStyle(fontFamily: vazir, fontSize: 11)),
                  trailing: Switch(
                    value: _val("include_iranian_flag", "1") == "1",
                    activeColor: const Color(AppColors.primary),
                    onChanged: (v) =>
                        _save({"include_iranian_flag": v ? "1" : "0"}),
                  ),
                ),
                _divider(),
                _logoTile("logo_right", "لوگوی سمت راست جلد (پیش‌فرض: سپاه)"),
                _divider(),
                _logoTile("logo_left", "لوگوی سمت چپ جلد (پیش‌فرض: بسیج)"),
                _divider(),
                _logoTile("app_logo_pdf", "لوگوی اصلی دیده‌بان در PDF"),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // ظاهر برنامه
          _sectionTitle("ظاهر برنامه"),
          Card(
            child: ListTile(
              leading: Icon(
                themeMode == ThemeMode.dark
                    ? Icons.dark_mode
                    : Icons.light_mode,
                color: const Color(AppColors.accent),
              ),
              title: const Text("حالت نمایش",
                  style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.w600)),
              subtitle: Text(
                themeMode == ThemeMode.dark ? "حالت تاریک" : "حالت روشن",
                style: const TextStyle(fontFamily: vazir, fontSize: 12),
              ),
              trailing: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: "light",
                      icon: Icon(Icons.light_mode, size: 18),
                      label: Text("روشن")),
                  ButtonSegment(
                      value: "dark",
                      icon: Icon(Icons.dark_mode, size: 18),
                      label: Text("تاریک")),
                ],
                selected: {themeMode == ThemeMode.dark ? "dark" : "light"},
                onSelectionChanged: (sel) {
                  AppState.instance.setThemeMode(
                      sel.first == "dark" ? ThemeMode.dark : ThemeMode.light);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          // داده‌ها
          _sectionTitle("داده‌ها"),
          Card(
            child: Column(
              children: [
                _settingsTile(
                  icon: Icons.table_view,
                  title: "خروجی اکسل فهرست اخبار (CSV)",
                  subtitle: const Text(
                      "فایل قابل باز شدن در Excel با پشتیبانی فارسی",
                      style: TextStyle(fontFamily: vazir, fontSize: 11)),
                  onTap: _exportCsv,
                ),
                _divider(),
                _settingsTile(
                  icon: Icons.backup_outlined,
                  title: "پشتیبان‌گیری و بازیابی کامل",
                  subtitle: const Text(
                      "در بخش «بیشتر» ← پشتیبان‌گیری و بازیابی",
                      style: TextStyle(fontFamily: vazir, fontSize: 11)),
                  onTap: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // درباره
          _sectionTitle("درباره برنامه"),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset("assets/images/logo_dideban.png",
                          width: 90, fit: BoxFit.contain),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(AppConstants.appTitle,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: vazir,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(AppColors.primary))),
                  const SizedBox(height: 4),
                  Text(
                    "نسخه ${AppConstants.appVersion} (اندروید) | طراحی و توسعه: ${AppConstants.developerName}",
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                        fontFamily: vazir,
                        fontSize: 12,
                        color: Color(AppColors.mediumGray)),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const AboutScreen()));
                      },
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: const Text("صفحه کامل درباره ما",
                          textDirection: TextDirection.rtl),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _divider() => Divider(height: 1, indent: 14, endIndent: 14);

  Widget _settingsTile({
    required IconData icon,
    required String title,
    Widget? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: const Color(AppColors.primary), size: 22),
      title: Text(title,
          style: const TextStyle(
              fontFamily: vazir,
              fontSize: 13,
              fontWeight: FontWeight.w600)),
      subtitle: subtitle is Text ? subtitle : null,
      trailing: trailing ?? const Icon(Icons.chevron_left, size: 20),
      onTap: onTap,
    );
  }

  Widget _logoTile(String key, String label) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.image_outlined,
          color: Color(AppColors.primary), size: 22),
      title: Text(label,
          style: const TextStyle(fontFamily: vazir, fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text(
        (_settings[key] ?? "").isEmpty
            ? "پیش‌فرض برنامه"
            : "انتخاب‌شده: ${(key == "app_logo_pdf" ? "logo_dideban" : _settings[key]!.split("/").last.replaceAll(".png", ""))}",
        style: const TextStyle(fontFamily: vazir, fontSize: 11),
      ),
      trailing: _logoPreview(key),
      onTap: () => _pickLogo(key, label),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(
          title,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: vazir,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
}
