/// screens/sources_screen.dart
/// مدیریت منابع خبری - متناظر SourceService ویندوز + لوگوی هر منبع
/// انواع منبع: وب‌سایت، خبرگزاری، روزنامه، Telegram، Eitaa، Rubika

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/article_service.dart';
import '../services/audit_service.dart';
import '../services/entity_service.dart';
import '../core/app_state.dart';

class SourcesScreen extends StatefulWidget {
  const SourcesScreen({super.key});

  @override
  State<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends State<SourcesScreen> {
  final EntityService _svc = EntityService();
  final AuditService _audit = AuditService();
  List<Source> _sources = [];
  Map<int, int> _usage = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await _svc.getSources(onlyActive: false);
      final u = await _svc.sourceUsageCounts();
      if (!mounted) return;
      setState(() {
        _sources = s;
        _usage = u;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("خطا در بارگذاری منابع: $e")));
    }
  }

  Future<void> _openForm([Source? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => _SourceFormDialog(existing: existing),
    );
    if (saved == true) {
      await _audit.log(
        userId: AppState.instance.currentUser?.id,
        username: AppState.instance.currentUser?.username,
        action: existing == null ? "source_add" : "source_update",
        entityType: "source",
        entityId: existing?.id,
        description: existing?.name ?? "منبع جدید",
      );
      _load();
    }
  }

  Future<void> _delete(Source s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف منبع"),
        content: Text("منبع «${s.name}» حذف شود؟ در صورت استفاده در اخبار، غیرفعال می‌شود."),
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
      await _svc.deleteSource(s.id!);
      await _audit.log(
          userId: AppState.instance.currentUser?.id,
          username: AppState.instance.currentUser?.username,
          action: "source_delete",
          entityType: "source",
          entityId: s.id,
          description: s.name);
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
        appBar: AppBar(title: const Text("مدیریت منابع خبری")),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openForm(),
          backgroundColor: const Color(AppColors.accent),
          foregroundColor: const Color(AppColors.white),
          icon: const Icon(Icons.add),
          label: const Text("منبع جدید",
              style: TextStyle(fontFamily: vazir, fontWeight: FontWeight.bold)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _sources.length,
                  itemBuilder: (ctx, i) {
                    final s = _sources[i];
                    final typeLabel =
                        sourceTypes[s.sourceType] ?? s.sourceType ?? "—";
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: s.logoPath != null && File(s.logoPath!).existsSync()
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(File(s.logoPath!),
                                    width: 46,
                                    height: 46,
                                    fit: BoxFit.contain))
                            : Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(AppColors.secondary)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.public,
                                    color: Color(AppColors.secondary))),
                        title: Text(
                          s.name,
                          style: TextStyle(
                            fontFamily: vazir,
                            fontWeight: FontWeight.bold,
                            color: s.isActive
                                ? null
                                : const Color(AppColors.mediumGray),
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("نوع: $typeLabel | اعتبار: ${s.reliability}/۵",
                                style: const TextStyle(fontFamily: vazir, fontSize: 12)),
                            if ((s.url ?? "").isNotEmpty)
                              Text(s.url!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontFamily: vazir, fontSize: 11.5)),
                            Text("${_usage[s.id] ?? 0} خبر مرتبط",
                                style: const TextStyle(
                                    fontFamily: vazir,
                                    fontSize: 11,
                                    color: Color(AppColors.accent))),
                          ],
                        ),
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
                            if (v == "edit") _openForm(s);
                            if (v == "delete") _delete(s);
                          },
                        ),
                        onTap: () => _openForm(s),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

/// فرم افزودن/ویرایش منبع
class _SourceFormDialog extends StatefulWidget {
  final Source? existing;
  const _SourceFormDialog({this.existing});

  @override
  State<_SourceFormDialog> createState() => _SourceFormDialogState();
}

class _SourceFormDialogState extends State<_SourceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _url;
  late TextEditingController _desc;
  String _type = "website";
  int _reliability = 3;
  String? _logoPath;

  final EntityService _svc = EntityService();
  final ArticleService _articles = ArticleService();

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _name = TextEditingController(text: s?.name ?? "");
    _url = TextEditingController(text: s?.url ?? "");
    _desc = TextEditingController(text: s?.description ?? "");
    _type = s?.sourceType ?? "website";
    _reliability = s?.reliability ?? 3;
    _logoPath = s?.logoPath;
  }

  Future<void> _pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final picked =
          await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
      if (picked == null) return;
      final saved = await _articles.saveLogo(picked.path);
      setState(() => _logoPath = saved);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("خطا در انتخاب تصویر: $e")));
      }
    }
  }

  Future<void> _pickBundled() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text("انتخاب لوگوی سازمانی همراه برنامه"),
        children: [
          for (final name in bundledOrgLogos)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, name),
              child: Row(
                children: [
                  Image.asset("assets/images/$name",
                      width: 40, height: 40, fit: BoxFit.contain),
                  const SizedBox(width: 10),
                  Text(bundledOrgLogoNames[name] ?? name,
                      style: const TextStyle(fontFamily: vazir)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected != null) {
      setState(() => _logoPath = "asset:$selected");
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final src = Source(
        id: widget.existing?.id,
        name: _name.text.trim(),
        sourceType: _type,
        url: _url.text.trim().isEmpty ? null : _url.text.trim(),
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        reliability: _reliability,
        logoPath: _logoPath,
        isActive: widget.existing?.isActive ?? true,
      );
      if (widget.existing == null) {
        await _svc.addSource(src);
      } else {
        await _svc.updateSource(src);
        await _svc.syncArticleSourceNames(src.id!, src.name);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Widget? _logoWidget() {
    if (_logoPath == null) return null;
    if (_logoPath!.startsWith("asset:")) {
      return Image.asset("assets/images/${_logoPath!.substring(6)}",
          width: 56, height: 56, fit: BoxFit.contain);
    }
    final f = File(_logoPath!);
    if (f.existsSync()) {
      return Image.file(f, width: 56, height: 56, fit: BoxFit.contain);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? "منبع خبری جدید" : "ویرایش منبع"),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                    labelText: "نام منبع *", hintText: "مثال: خبرگزاری ایرنا"),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? "نام منبع الزامی است" : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: "نوع منبع"),
                items: [
                  for (final e in sourceTypes.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _type = v ?? "website"),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _url,
                decoration: const InputDecoration(
                    labelText: "آدرس (لینک)",
                    hintText: "https://... یا لینک کانال"),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text("سطح اعتبار:",
                      style: TextStyle(fontFamily: vazir, fontSize: 13)),
                  Expanded(
                    child: Slider(
                      value: _reliability.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      label: toFa(_reliability),
                      onChanged: (v) =>
                          setState(() => _reliability = v.round()),
                    ),
                  ),
                ],
              ),
              TextFormField(
                controller: _desc,
                decoration: const InputDecoration(
                    labelText: "توضیحات", maxLines: 2),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_logoWidget() != null) ...[
                    _logoWidget()!,
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickBundled,
                          icon: const Icon(Icons.image_outlined, size: 16),
                          label: const Text("لوگوهای برنامه",
                              style: TextStyle(fontFamily: vazir, fontSize: 12)),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickFromGallery,
                          icon: const Icon(Icons.photo_library_outlined, size: 16),
                          label: const Text("گالری",
                              style: TextStyle(fontFamily: vazir, fontSize: 12)),
                        ),
                        if (_logoPath != null)
                          IconButton(
                            onPressed: () => setState(() => _logoPath = null),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("انصراف")),
        ElevatedButton(onPressed: _save, child: const Text("ذخیره")),
      ],
    );
  }

  static String toFa(int n) => n.toString();
}
