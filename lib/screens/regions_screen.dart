/// screens/regions_screen.dart
/// مدیریت مناطق جغرافیایی: خوی، شهرستان‌های آذربایجان غربی، سایر مناطق کشور

import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/audit_service.dart';
import '../services/entity_service.dart';
import '../core/app_state.dart';

class RegionsScreen extends StatefulWidget {
  const RegionsScreen({super.key});

  @override
  State<RegionsScreen> createState() => _RegionsScreenState();
}

class _RegionsScreenState extends State<RegionsScreen> {
  final EntityService _svc = EntityService();
  final AuditService _audit = AuditService();
  List<Region> _regions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await _svc.getRegions(onlyActive: false);
      if (!mounted) return;
      setState(() {
        _regions = r;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("خطا در بارگذاری مناطق: $e")));
    }
  }

  Future<void> _openForm([Region? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? "");
    String? parent = existing?.parentName;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? "منطقه جدید" : "ویرایش منطقه"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                  labelText: "نام منطقه *", hintText: "مثال: خوی"),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: parent,
              decoration: const InputDecoration(labelText: "والد (اختیاری)"),
              items: [
                const DropdownMenuItem(value: null, child: Text("— بدون والد —")),
                ..._regions
                    .where((r) => r.id != existing?.id)
                    .map((r) => DropdownMenuItem(value: r.name, child: Text(r.name))),
              ],
              onChanged: (v) => parent = v,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("انصراف")),
          ElevatedButton(
            onPressed: () async {
              try {
                if (existing == null) {
                  await _svc.addRegion(nameCtrl.text, parentName: parent);
                  await _audit.log(
                      userId: AppState.instance.currentUser?.id,
                      username: AppState.instance.currentUser?.username,
                      action: "region_add",
                      entityType: "region",
                      description: nameCtrl.text);
                } else {
                  await _svc.updateRegion(existing.id!, nameCtrl.text,
                      parentName: parent);
                  await _audit.log(
                      userId: AppState.instance.currentUser?.id,
                      username: AppState.instance.currentUser?.username,
                      action: "region_update",
                      entityType: "region",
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

  Future<void> _delete(Region r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف منطقه"),
        content: Text("منطقه «${r.name}» حذف شود؟"),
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
      await _svc.deleteRegion(r.id!);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "region_delete",
          entityType: "region",
          entityId: r.id,
          description: r.name);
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
        appBar: AppBar(title: const Text("مدیریت مناطق")),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(),
          backgroundColor: const Color(AppColors.accent),
          foregroundColor: const Color(AppColors.white),
          icon: const Icon(Icons.add),
          label: const Text("منطقه جدید",
              style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _regions.length,
                  itemBuilder: (ctx, i) {
                    final r = _regions[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.place_outlined,
                            color: Color(AppColors.secondary)),
                        title: Text(r.name,
                            style: const TextStyle(
                                fontFamily: vazir,
                                fontWeight: FontWeight.bold)),
                        subtitle: r.parentName != null
                            ? Text("زیرمجموعه: ${r.parentName}",
                                style: const TextStyle(fontFamily: vazir, fontSize: 12))
                            : const Text("منطقه اصلی",
                                style: TextStyle(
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
                            if (v == "edit") _openForm(r);
                            if (v == "delete") _delete(r);
                          },
                        ),
                        onTap: () => _openForm(r),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
