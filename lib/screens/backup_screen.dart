/// screens/backup_screen.dart
/// پشتیبان‌گیری و بازیابی - متناظر ui/backup/backup_view.py ویندوز
/// فایل پشتیبان = ZIP شامل پایگاه‌داده + تصاویر اخبار + لوگوهای منابع

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../services/audit_service.dart';
import '../services/backup_service.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final BackupService _svc = BackupService();
  final AuditService _audit = AuditService();
  List<FileSystemEntity> _backups = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _svc.listBackups();
    if (!mounted) return;
    setState(() => _backups = list);
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final path = await _svc.createBackup();
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "backup_create",
          entityType: "backup",
          description: path.split("/").last);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("پشتیبان با موفقیت ایجاد شد: ${path.split("/").last}")));
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطا در پشتیبان‌گیری: $e")));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _restore(String path) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("بازیابی پشتیبان"),
        content: const Text(
            "هشدار: با بازیابی، تمام اطلاعات فعلی با محتوای فایل پشتیبان جایگزین می‌شود.\n\nبرنامه پس از بازیابی به صفحه ورود بازمی‌گردد. ادامه می‌دهید؟"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(AppColors.danger)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("بازیابی")),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await _svc.restoreBackup(path);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "backup_restore",
          entityType: "backup",
          description: path.split("/").last);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("بازیابی با موفقیت انجام شد.")));
      if (mounted) {
        AppState.instance.setUser(null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطا در بازیابی: $e")));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pickAndRestore() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ["zip"],
      );
      if (result == null || result.files.single.path == null) return;
      await _restore(result.files.single.path!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطا در انتخاب فایل: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("پشتیبان‌گیری و بازیابی")),
        body: _busy
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text("در حال انجام عملیات...",
                        style: TextStyle(fontFamily: vazir)),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Card(
                    color: const Color(AppColors.primary).withOpacity(0.06),
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: Color(AppColors.primary), size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "فایل پشتیبان شامل پایگاه‌داده، تصاویر اخبار و لوگوهای منابع است. برای حفظ اطلاعات، نسخه پشتیبان را به‌صورت دوره‌ای تهیه کنید.",
                              style: TextStyle(fontFamily: vazir, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _create,
                          icon: const Icon(Icons.backup),
                          label: const Text("ایجاد پشتیبان جدید",
                              style: TextStyle(fontFamily: vazir)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickAndRestore,
                          icon: const Icon(Icons.restore),
                          label: const Text("بازیابی از فایل",
                              style: TextStyle(fontFamily: vazir)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text("پشتیبان‌های موجود",
                      style: TextStyle(
                          fontFamily: vazir,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 8),
                  if (_backups.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text("هنوز پشتیبانی تهیه نشده است.",
                          style: TextStyle(fontFamily: vazir, fontSize: 13)),
                    )
                  else
                    for (final b in _backups)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.archive_outlined,
                              color: Color(AppColors.secondary)),
                          title: Text(
                            b.path.split("/").last,
                            style: const TextStyle(
                                fontFamily: vazir, fontSize: 12.5),
                          ),
                          subtitle: Text(
                            _fileInfo(b),
                            style: const TextStyle(
                                fontFamily: vazir, fontSize: 11),
                          ),
                          trailing: PopupMenuButton<String>(
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                  value: "share",
                                  child: Text("ارسال/ذخیره بیرونی",
                                      style: TextStyle(fontFamily: vazir))),
                              const PopupMenuItem(
                                  value: "restore",
                                  child: Text("بازیابی",
                                      style: TextStyle(fontFamily: vazir))),
                              const PopupMenuItem(
                                  value: "delete",
                                  child: Text("حذف",
                                      style: TextStyle(fontFamily: vazir))),
                            ],
                            onSelected: (v) {
                              if (v == "share") _svc.shareBackup(b.path);
                              if (v == "restore") _restore(b.path);
                              if (v == "delete") _svc.deleteBackup(b.path).then((_) => _load());
                            },
                          ),
                        ),
                      ),
                ],
              ),
      ),
    );
  }

  String _fileInfo(FileSystemEntity e) {
    final f = File(e.path);
    try {
      final st = f.statSync();
      final sizeMB = (st.size / (1024 * 1024)).toStringAsFixed(1);
      final dt = st.modified;
      return "${jalaliStr(dt)} | $sizeMB مگابایت";
    } catch (_) {
      return "";
    }
  }
}
