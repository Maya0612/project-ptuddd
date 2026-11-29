import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../core/theme/app_theme.dart';
import 'change_password_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  /// Test seam: Profile resolver phục vụ kiểm thử đơn vị giao diện
  @visibleForTesting
  final Future<Map<String, dynamic>?> Function(String id)? profileResolver;

  /// Test seam: User ID resolver phục vụ kiểm thử
  @visibleForTesting
  final String? Function()? currentUserIdGetter;

  @visibleForTesting
  const AuthGate.testing({
    super.key,
    this.profileResolver,
    this.currentUserIdGetter,
  });

  const AuthGate({super.key})
    : profileResolver = null,
      currentUserIdGetter = null;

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
    _init();
  }

  Future<void> _init() async {
    await Future.microtask(() {});
    if (!mounted) return;

    if (widget.currentUserIdGetter != null) {
      _load(widget.currentUserIdGetter!());
      return;
    }

    if (!SupabaseConfig.isInitialized) {
      if (mounted) {
        setState(() => _loading = false);
      }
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
      final p = widget.profileResolver != null
          ? await widget.profileResolver!(id)
          : await supabase.from('profiles').select().eq('id', id).single();
      if (mounted && generation == _generation) setState(() => _profile = p);
    } catch (_) {
      /* Fail closed; retry below. */
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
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
        p['must_change_password'] is! bool) {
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
    }
    if (p['must_change_password'] == true) {
      return ChangePasswordScreen(
        key: ValueKey(_id),
        requiredChange: true,
        onChanged: () => _load(_id),
      );
    }
    return HomeScreen(key: ValueKey(_id), initialProfile: p);
  }
}

class SplashLoadingView extends StatelessWidget {
  const SplashLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'HỆ THỐNG HỖ TRỢ ĐỒ ÁN TỐT NGHIỆP CHO SINH VIÊN',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Đang kiểm tra phiên đăng nhập...',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
