/// screens/users_screen.dart
/// مدیریت کاربران - متناظر ui/users/users_view.py ویندوز
/// نقش‌ها: مدیر سامانه، مسئول پایش، کارشناس بررسی، تهیه‌کننده گزارش، مشاهده‌گر

import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/audit_service.dart';
import '../services/entity_service.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final EntityService _svc = EntityService();
  final AuditService _audit = AuditService();
  List<User> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final users = await _svc.getUsers();
    if (!mounted) return;
    setState(() {
      _users = users;
      _loading = false;
    });
  }

  Future<void> _openForm([User? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.fullName ?? "");
    final userCtrl = TextEditingController(text: existing?.username ?? "");
    final emailCtrl = TextEditingController(text: existing?.email ?? "");
    final passCtrl = TextEditingController();
    String role = existing?.role ?? "monitor";
    bool active = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(existing == null ? "کاربر جدید" : "ویرایش کاربر"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: userCtrl,
                  enabled: existing == null,
                  decoration:
                      const InputDecoration(labelText: "نام کاربری *"),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: "نام و نام خانوادگی *"),
                ),
                const SizedBox(height: 8),
                if (existing == null)
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: "گذرواژه *",
                        helperText: "حداقل ۶ کاراکتر"),
                  ),
                if (existing == null) const SizedBox(height: 8),
                TextFormField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: "ایمیل"),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: "نقش کاربری *"),
                  items: [
                    for (final e in userRoles.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setD(() => role = v ?? "monitor"),
                ),
                if (existing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("کاربر فعال",
                        style: TextStyle(fontFamily: vazir, fontSize: 13)),
                    value: active,
                    onChanged: (v) => setD(() => active = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text("انصراف")),
            ElevatedButton(
              onPressed: () async {
                try {
                  if (existing == null) {
                    await _svc.addUser(
                      User(
                        username: userCtrl.text,
                        fullName: nameCtrl.text,
                        email: emailCtrl.text.isEmpty ? null : emailCtrl.text,
                        role: role,
                        isActive: true,
                      ),
                      passCtrl.text,
                    );
                    await _audit.log(
                        userId: AppState.instance.currentUser?.id,
                        username: AppState.instance.currentUser?.username,
                        action: "user_add",
                        entityType: "user",
                        description: userCtrl.text);
                  } else {
                    await _svc.updateUser(User(
                      id: existing.id,
                      username: existing.username,
                      fullName: nameCtrl.text,
                      email: emailCtrl.text.isEmpty ? null : emailCtrl.text,
                      role: role,
                      isActive: active,
                    ));
                    await _audit.log(
                        userId: AppState.instance.currentUser?.id,
                        username: AppState.instance.currentUser?.username,
                        action: "user_update",
                        entityType: "user",
                        entityId: existing.id,
                        description: nameCtrl.text);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: const Text("ذخیره"),
            ),
          ],
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _resetPassword(User u) async {
    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("بازنشانی گذرواژه - ${u.username}"),
        content: TextFormField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
              labelText: "گذرواژه جدید", helperText: "حداقل ۶ کاراکتر"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
            onPressed: () async {
              try {
                await _svc.resetPassword(u.id!, passCtrl.text);
                await _audit.log(
                    userId: AppState.instance.currentUser?.id,
                    username: AppState.instance.currentUser?.username,
                    action: "user_update",
                    entityType: "user",
                    entityId: u.id,
                    description: "بازنشانی گذرواژه ${u.username}");
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                ScaffoldMessenger.of(ctx)
                    .showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text("ثبت"),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("گذرواژه با موفقیت بازنشانی شد.")));
    }
  }

  Future<void> _deactivate(User u) async {
    try {
      await _svc.deleteUser(u.id!,
          currentUserId: AppState.instance.currentUser!.id!);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "user_delete",
          entityType: "user",
          entityId: u.id,
          description: u.username);
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
        _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("مدیریت کاربران")),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(),
          backgroundColor: const Color(AppColors.accent),
          foregroundColor: const Color(AppColors.white),
          icon: const Icon(Icons.add),
          label: const Text("کاربر جدید",
              style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _users.length,
                  itemBuilder: (ctx, i) {
                    final u = _users[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(AppColors.primary),
                          child: Text(
                            u.fullName.isNotEmpty
                                ? u.fullName.substring(0, 1)
                                : "ک",
                            style: const TextStyle(
                                color: Color(AppColors.white),
                                fontFamily: vazir),
                          ),
                        ),
                        title: Text(
                          "${u.fullName} (${u.username})",
                          style: TextStyle(
                            fontFamily: vazir,
                            fontWeight: FontWeight.bold,
                            color: u.isActive
                                ? null
                                : const Color(AppColors.mediumGray),
                          ),
                        ),
                        subtitle: Text(
                          "${userRoles[u.role] ?? u.role}${u.isActive ? "" : " | غیرفعال"}",
                          style: const TextStyle(fontFamily: vazir, fontSize: 12),
                        ),
                        trailing: PopupMenuButton<String>(
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                                value: "edit",
                                child: Text("ویرایش",
                                    style: TextStyle(fontFamily: vazir))),
                            const PopupMenuItem(
                                value: "reset",
                                child: Text("بازنشانی گذرواژه",
                                    style: TextStyle(fontFamily: vazir))),
                            if (u.id != AppState.instance.currentUser?.id)
                              const PopupMenuItem(
                                  value: "deactivate",
                                  child: Text("غیرفعال‌سازی",
                                      style: TextStyle(fontFamily: vazir))),
                          ],
                          onSelected: (v) {
                            if (v == "edit") _openForm(u);
                            if (v == "reset") _resetPassword(u);
                            if (v == "deactivate") _deactivate(u);
                          },
                        ),
                        onTap: () => _openForm(u),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
