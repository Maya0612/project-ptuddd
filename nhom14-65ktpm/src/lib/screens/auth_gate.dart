import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'change_password_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AuthState>? _sub;
  String? _id;
  Map<String, dynamic>? _profile;
  bool _loading = true;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    if (!SupabaseConfig.isInitialized) {
      _loading = false;
      return;
    }
    _sub = supabase.auth.onAuthStateChange.listen(
      (event) {
        final id = event.session?.user.id;
        if (id != _id) {
          if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          _load(id);
        }
      },
      onError: (Object e) {
        if (mounted) _load(supabase.auth.currentUser?.id);
      },
    );
    _load(supabase.auth.currentUser?.id);
  }

  Future<void> _load(String? id) async {
    if (!mounted) return;
    final generation = ++_generation;
    setState(() {
      _id = id;
      _profile = null;
      _loading = id != null;
    });
    if (id == null) return;
    try {
      final p = await supabase.from('profiles').select().eq('id', id).single();
      if (mounted && generation == _generation) setState(() => _profile = p);
    } catch (_) {
      /* Fail closed; retry below. */
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SplashLoadingView();
    if (_id == null) return const LoginScreen();
    final p = _profile;
    if (p == null ||
        !['student', 'lecturer', 'admin'].contains(p['role']) ||
        p['must_change_password'] is! bool)
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Không thể xác minh hồ sơ.'),
              TextButton(
                onPressed: () => _load(_id),
                child: const Text('Thử lại'),
              ),
              TextButton(
                onPressed: () => supabase.auth.signOut(),
                child: const Text('Đăng xuất'),
              ),
            ],
          ),
        ),
      );
    if (p['must_change_password'] == true)
      return ChangePasswordScreen(
        key: ValueKey(_id),
        requiredChange: true,
        onChanged: () => _load(_id),
      );
    return HomeScreen(key: ValueKey(_id), initialProfile: p);
  }
}

class SplashLoadingView extends StatelessWidget {
  const SplashLoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
