/// screens/categories_screen.dart
/// مدیریت دسته‌بندی‌ها - متناظر ui/categories/categories_view.py ویندوز

import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/audit_service.dart';
import '../core/app_state.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final ArticleService _svc = ArticleService();
  final AuditService _audit = AuditService();
  List<Category> _cats = [];
  Map<int, int> _usage = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final cats = await _svc.getCategories(onlyActive: false);
    final usage = await _svc.categoryUsageCounts();
    if (!mounted) return;
    setState(() {
      _cats = cats;
      _usage = usage;
      _loading = false;
    });
  }

  Future<void> _openForm([Category? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? "");
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? "دسته‌بندی جدید" : "ویرایش دسته‌بندی"),
        content: TextFormField(
          controller: nameCtrl,
          decoration: const InputDecoration(
              labelText: "نام دسته‌بندی *", hintText: "مثال: اخبار عمرانی"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
            onPressed: () async {
              try {
                if (existing == null) {
                  await _svc.addCategory(nameCtrl.text);
                  await _audit.log(
                      userId: AppState.instance.currentUser?.id,
                      username: AppState.instance.currentUser?.username,
                      action: "category_add",
                      entityType: "category",
                      description: nameCtrl.text);
                } else {
                  await _svc.updateCategory(existing.id!, nameCtrl.text);
                  await _audit.log(
                      userId: AppState.instance.currentUser?.id,
                      username: AppState.instance.currentUser?.username,
                      action: "category_update",
                      entityType: "category",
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
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Category c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف دسته‌بندی"),
        content: Text("دسته‌بندی «${c.name}» حذف شود؟"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(AppColors.danger)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("حذف")),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _svc.deleteCategory(c.id!);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "category_delete",
          entityType: "category",
          entityId: c.id,
          description: c.name);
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
        appBar: AppBar(title: const Text("مدیریت دسته‌بندی‌ها")),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(),
          backgroundColor: const Color(AppColors.accent),
          foregroundColor: const Color(AppColors.white),
          icon: const Icon(Icons.add),
          label: const Text("دسته جدید",
              style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _cats.length,
                  itemBuilder: (ctx, i) {
                    final c = _cats[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(AppColors.primary).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.category_outlined,
                              color: Color(AppColors.primary)),
                        ),
                        title: Text(c.name,
                            style: const TextStyle(
                                fontFamily: vazir,
                                fontWeight: FontWeight.bold)),
                        subtitle: Text("${_usage[c.id] ?? 0} خبر ثبت‌شده",
                            style: const TextStyle(
                                fontFamily: vazir,
                                fontSize: 12,
                                color: Color(AppColors.accent))),
                        trailing: PopupMenuButton<String>(
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                                value: "edit",
                                child: Text("ویرایش",
                                    style: TextStyle(fontFamily: vazir))),
                            const PopupMenuItem(
                                value: "delete",
                                child: Text("حذف",
                                    style: TextStyle(fontFamily: vazir))),
                          ],
                          onSelected: (v) {
                            if (v == "edit") _openForm(c);
                            if (v == "delete") _delete(c);
                          },
                        ),
                        onTap: () => _openForm(c),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
