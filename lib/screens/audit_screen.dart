/// screens/audit_screen.dart
/// سابقه عملیات (حسابرسی) - متناظر ui/audit/audit_view.py ویندوز

import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/theme.dart';
import '../services/audit_service.dart';

class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key});

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  final AuditService _svc = AuditService();
  String? _filter;
  List<dynamic> _logs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final logs = await _svc.getLogs(action: _filter);
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("سابقه عملیات (حسابرسی)")),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: DropdownButtonFormField<String>(
                value: _filter,
                decoration:
                    const InputDecoration(labelText: "فیلتر نوع عملیات"),
                items: [
                  const DropdownMenuItem(value: null, child: Text("همه عملیات")),
                  ...AuditService.actionLabels.entries.map(
                    (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value,
                            style: const TextStyle(fontFamily: vazir))),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _filter = v);
                  _load();
                },
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _logs.isEmpty
                      ? const Center(
                          child: Text("رکوردی ثبت نشده است",
                              style: TextStyle(fontFamily: vazir)),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _logs.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final log = _logs[i];
                            final label = AuditService.actionLabels[log.action] ??
                                log.action;
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.history,
                                  size: 18, color: Color(AppColors.secondary)),
                              title: Text(label,
                                  style: const TextStyle(
                                      fontFamily: vazir,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                "${log.username ?? "سیستم"} | ${log.description ?? ""}",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontFamily: vazir, fontSize: 11.5),
                              ),
                              trailing: Text(
                                jalaliDateTime(DateTime.tryParse(log.createdAt)),
                                style: const TextStyle(
                                    fontFamily: vazir,
                                    fontSize: 10.5,
                                    color: Color(AppColors.mediumGray)),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
