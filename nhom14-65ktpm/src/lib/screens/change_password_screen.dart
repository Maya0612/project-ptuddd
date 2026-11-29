import 'package:flutter/material.dart';

import '../core/supabase_config.dart';
import '../services/account_service.dart';

class ChangePasswordScreen extends StatefulWidget {
  final bool requiredChange;
  final VoidCallback? onChanged;
  const ChangePasswordScreen({
    super.key,
    this.requiredChange = false,
    this.onChanged,
  });
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController(),
      _new = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AccountService.call('change-password', {
        'current_password': _old.text,
        'new_password': _new.text,
        'confirm_password': _confirm.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đổi mật khẩu thành công.')));
      if (widget.requiredChange) {
        widget.onChanged?.call();
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.requiredChange ? 'Đổi mật khẩu lần đầu' : 'Đổi mật khẩu',
      ),
      automaticallyImplyLeading: !widget.requiredChange,
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.requiredChange)
                    const Text(
                      'Bạn phải đổi mật khẩu trước khi sử dụng hệ thống.',
                    ),
                  for (final entry in [
                    (_old, 'Mật khẩu hiện tại'),
                    (_new, 'Mật khẩu mới'),
                    (_confirm, 'Xác nhận mật khẩu'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TextFormField(
                        controller: entry.$1,
                        obscureText: true,
                        enabled: !_busy,
                        decoration: InputDecoration(labelText: entry.$2),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Không được để trống';
                          }
                          if (entry.$1 == _new &&
                              (v.length < 6 ||
                                  v.length > 72 ||
                                  v == _old.text ||
                                  v == '123456')) {
                            return 'Mật khẩu mới 6–72 ký tự, khác mật khẩu cũ';
                          }
                          if (entry.$1 == _confirm && v != _new.text) {
                            return 'Mật khẩu không khớp';
                          }
                          return null;
                        },
                      ),
                    ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(_busy ? 'Đang xử lý...' : 'Đổi mật khẩu'),
                  ),
                  if (widget.requiredChange)
                    TextButton(
                      onPressed: _busy ? null : () => supabase.auth.signOut(),
                      child: const Text('Đăng xuất'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
