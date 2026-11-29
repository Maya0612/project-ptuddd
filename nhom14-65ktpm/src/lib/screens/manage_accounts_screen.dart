import 'package:flutter/material.dart';

import '../services/account_service.dart';

class ManageAccountsScreen extends StatefulWidget {
  const ManageAccountsScreen({super.key});
  @override
  State<ManageAccountsScreen> createState() => _ManageAccountsScreenState();
}

class _ManageAccountsScreenState extends State<ManageAccountsScreen> {
  List<Map<String, dynamic>> _accounts = [];
  String _query = '';
  String? _error;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await AccountService.call('manage-accounts', {
        'action': 'list',
      });
      if (mounted) {
        setState(
          () => _accounts = (d['accounts'] as List)
              .map((x) => Map<String, dynamic>.from(x as Map))
              .toList(),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _execute(Map<String, dynamic> body) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await AccountService.call('manage-accounts', body);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Thông tin tài khoản'),
          content: SelectableText(
            'Email: ${d['email'] ?? 'Email hiện tại'}\nMật khẩu tạm: ${d['temporary_password']}\nChỉ gửi riêng cho chủ tài khoản.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final name = TextEditingController(),
        code = TextEditingController(),
        cls = TextEditingController();
    final form = GlobalKey<FormState>();
    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Tạo tài khoản sinh viên'),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final e in [
                    (name, 'Họ tên'),
                    (code, 'Mã sinh viên'),
                    (cls, 'Lớp'),
                  ])
                    TextFormField(
                      controller: e.$1,
                      decoration: InputDecoration(labelText: e.$2),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Bắt buộc';
                        }
                        if (e.$1 == code &&
                            !RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                          return 'Mã sinh viên gồm 10 số';
                        }
                        return null;
                      },
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(c, {
                    'action': 'create',
                    'full_name': name.text.trim(),
                    'student_code': code.text.trim(),
                    'class_name': cls.text.trim(),
                  });
                }
              },
              child: const Text('Tạo'),
            ),
          ],
        ),
      );
      if (mounted && result != null) await _execute(result);
    } finally {
      name.dispose();
      code.dispose();
      cls.dispose();
    }
  }

  Future<void> _reset(Map<String, dynamic> a) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Reset mật khẩu?'),
        content: Text('Cấp mật khẩu tạm mới cho ${a['full_name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (mounted && yes == true) {
      await _execute({'action': 'reset_password', 'id': a['id']});
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _accounts
        .where(
          (a) => [
            a['full_name'],
            a['student_code'],
            a['class_name'],
            a['role'],
          ].join(' ').toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Tìm tài khoản',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : _create,
                    child: const Text('Tạo sinh viên'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _load,
                    child: const Text('Tải lại'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(_error!),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (c, i) {
              final a = rows[i];
              return ListTile(
                title: Text('${a['full_name']}'),
                subtitle: Text(
                  '${a['student_code'] ?? '—'} · ${a['class_name'] ?? '—'} · ${a['role']} ${a['must_change_password'] == true ? '· Chờ đổi mật khẩu' : ''}',
                ),
                trailing: a['role'] == 'student'
                    ? IconButton(
                        tooltip: 'Reset mật khẩu',
                        onPressed: _busy ? null : () => _reset(a),
                        icon: const Icon(Icons.lock_reset),
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}
