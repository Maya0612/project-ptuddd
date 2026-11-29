import 'package:flutter/material.dart';

import '../core/supabase_config.dart';
import '../core/theme/app_theme.dart';
import 'personal_topics_screen.dart';
import 'module_placeholder_screen.dart';
import 'planning_tab_screen.dart';
import 'project_approval_screen.dart';
import 'project_repository_screen.dart';
import 'change_password_screen.dart';
import 'manage_accounts_screen.dart';

class AppNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int targetIndex;

  const AppNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.targetIndex,
  });
}

class HomeScreen extends StatefulWidget {
  final String title;
  final Map<String, dynamic>? initialProfile;
  const HomeScreen({
    super.key,
    this.title = 'Hệ thống hỗ trợ đồ án tốt nghiệp',
    this.initialProfile,
  });
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _userProfile;
  String? _profileError;
  bool _isProfileLoading = false;
  bool _isLoggingOut = false;
  static const List<AppNavItem> _allNavItems = [
    AppNavItem(
      label: 'Tổng quan',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      targetIndex: 0,
    ),
    AppNavItem(
      label: 'Kho đồ án',
      icon: Icons.library_books_outlined,
      activeIcon: Icons.library_books_rounded,
      targetIndex: 1,
    ),
    AppNavItem(
      label: 'AI gợi ý',
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      targetIndex: 2,
    ),
    AppNavItem(
      label: 'Đề tài cá nhân',
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
      targetIndex: 3,
    ),
    AppNavItem(
      label: 'Kế hoạch',
      icon: Icons.calendar_month_outlined,
      activeIcon: Icons.calendar_month_rounded,
      targetIndex: 4,
    ),
    AppNavItem(
      label: 'Hồ sơ',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      targetIndex: 5,
    ),
  ];

  String? get _currentRole {
    final role = (_userProfile?['role'] as String?)?.trim().toLowerCase();
    if (role == 'student' || role == 'lecturer' || role == 'admin') {
      return role;
    }
    return null;
  }

  List<AppNavItem> get _visibleNavItems {
    final role = _currentRole;
    if (role == null) {
      // Khi chưa tải được profile hoặc tải thất bại, không mặc định student
      return _allNavItems
          .where((item) => item.targetIndex == 0 || item.targetIndex == 5)
          .toList();
    }
    if (role == 'student') {
      return _allNavItems;
    }
    return [
      AppNavItem(
        label: 'Tổng quan',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        targetIndex: 0,
      ),
      AppNavItem(
        label: role == 'admin' ? 'Quản lý kho đồ án' : 'Kho đồ án',
        icon: Icons.library_books_outlined,
        activeIcon: Icons.library_books_rounded,
        targetIndex: 1,
      ),
      AppNavItem(
        label: 'Duyệt đề xuất',
        icon: Icons.fact_check_outlined,
        activeIcon: Icons.fact_check_rounded,
        targetIndex: 6,
      ),
      if (role == 'admin')
        const AppNavItem(
          label: 'Quản lý tài khoản',
          icon: Icons.people_outline,
          activeIcon: Icons.people,
          targetIndex: 7,
        ),
      AppNavItem(
        label: 'Hồ sơ',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        targetIndex: 5,
      ),
    ];
  }

  String get _roleLabel => switch (_currentRole) {
    'admin' => 'Quản trị viên',
    'lecturer' => 'Giảng viên',
    'student' => 'Sinh viên',
    _ => 'Chưa xác định',
  };

  @override
  void initState() {
    super.initState();
    _userProfile = widget.initialProfile;
    if (_userProfile == null) _fetchUserProfile();
  }

  Future<void> _fetchUserProfile() async {
    if (!SupabaseConfig.isInitialized) return;
    final id = supabase.auth.currentUser?.id;
    if (id == null) return;
    setState(() {
      _isProfileLoading = true;
      _profileError = null;
    });
    try {
      final p = await supabase.from('profiles').select().eq('id', id).single();
      if (mounted && supabase.auth.currentUser?.id == id) {
        setState(() => _userProfile = p);
      }
    } catch (_) {
      if (mounted) setState(() => _profileError = 'Không thể tải hồ sơ.');
    } finally {
      if (mounted) setState(() => _isProfileLoading = false);
    }
  }

  Future<void> _handleSignOut() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
            SizedBox(width: 8),
            Text('Xác nhận đăng xuất'),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản hiện tại không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.textLight,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    if (!SupabaseConfig.isInitialized) return;
    setState(() => _isLoggingOut = true);
    try {
      await supabase.auth.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể đăng xuất. Thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  void _onNavDestinationSelected(int i) {
    if (_visibleNavItems.any((x) => x.targetIndex == i)) {
      setState(() => _selectedIndex = i);
    }
  }

  String get _name {
    final raw = (_userProfile?['full_name'] as String?)?.trim();
    return (raw != null && raw.isNotEmpty) ? raw : 'Người dùng';
  }

  String get _email => SupabaseConfig.isInitialized
      ? supabase.auth.currentUser?.email ?? '—'
      : '—';
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final valid = _visibleNavItems.any(
      (item) => item.targetIndex == _selectedIndex,
    );
    final content = _isProfileLoading
        ? const Center(child: CircularProgressIndicator())
        : _profileError != null
        ? Center(
            child: TextButton(
              onPressed: _fetchUserProfile,
              child: Text('$_profileError Thử lại'),
            ),
          )
        : valid
        ? _buildCurrentView()
        : _buildOverviewTab();
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: const Text(
                'Hỗ trợ đồ án',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: 'Hồ sơ',
                  onPressed: () => _onNavDestinationSelected(5),
                  icon: const Icon(Icons.person_outline),
                ),
                IconButton(
                  tooltip: 'Đăng xuất',
                  onPressed: _isLoggingOut ? null : _handleSignOut,
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
      drawer: wide
          ? null
          : Drawer(child: SafeArea(child: _buildSidebar(true, drawer: true))),
      body: SafeArea(
        top: wide,
        child: Row(
          children: [
            if (wide) _buildSidebar(MediaQuery.sizeOf(context).width >= 1150),
            Expanded(
              child: Column(
                children: [
                  if (wide) _buildTopHeader(),
                  Expanded(
                    child: ColoredBox(
                      color: AppColors.background,
                      child: content,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(bottom: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ),
        const SizedBox(width: 16),
        const Icon(Icons.person_rounded, color: AppColors.primary),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                _email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Đăng xuất',
          onPressed: _isLoggingOut ? null : _handleSignOut,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    ),
  );
  Widget _buildSidebar(bool extended, {bool drawer = false}) {
    return Container(
      width: drawer ? double.infinity : (extended ? 240 : 76),
      decoration: const BoxDecoration(
        color: AppColors.deep,
        border: Border(right: BorderSide(color: AppColors.deep, width: 1)),
      ),
      child: Column(
        children: [
          // Logo & Tên ứng dụng
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 12),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                if (extended) ...[
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'TLU - ĐỒ ÁN TỐT NGHIỆP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.15)),

          // Danh sách các mục điều hướng
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              itemCount: _visibleNavItems.length,
              itemBuilder: (context, index) {
                final item = _visibleNavItems[index];
                final isSelected = _selectedIndex == item.targetIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Material(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      key: ValueKey('nav_item_${item.targetIndex}'),
                      onTap: () {
                        if (drawer) Navigator.of(context).pop();
                        _onNavDestinationSelected(item.targetIndex);
                      },
                      borderRadius: BorderRadius.circular(8),
                      hoverColor: Colors.white.withValues(alpha: 0.08),
                      splashColor: Colors.white.withValues(alpha: 0.12),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: extended ? 12 : 0,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: extended
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 20,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.65),
                            ),
                            if (extended) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.65),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Divider(height: 1, color: Colors.white.withValues(alpha: 0.15)),
          // Nút Đăng xuất ở chân Sidebar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: SizedBox(
              width: double.infinity,
              child: InkWell(
                onTap: _isLoggingOut
                    ? null
                    : () {
                        if (drawer) Navigator.of(context).pop();
                        _handleSignOut();
                      },
                borderRadius: BorderRadius.circular(8),
                hoverColor: Colors.white.withValues(alpha: 0.08),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: extended ? 12 : 0,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: extended
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      _isLoggingOut
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            )
                          : Icon(
                              Icons.logout_rounded,
                              color: Colors.white.withValues(alpha: 0.65),
                              size: 20,
                            ),
                      if (extended) ...[
                        const SizedBox(width: 12),
                        Text(
                          'Đăng xuất',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Xin chào, $_name',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _roleLabel,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildQuickAccessSection(),
          ],
        ),
      ),
    ),
  );
  Widget _buildQuickAccessSection() {
    final allQuickModules = _visibleNavItems
        .where((item) => item.targetIndex != 0)
        .map(
          (item) => _QuickAccessItem(
            title: item.label,
            subtitle: switch (item.targetIndex) {
              1 =>
                _currentRole == 'admin'
                    ? 'Quản lý dữ liệu đồ án'
                    : 'Tra cứu đề tài khóa trước',
              2 => 'Gợi ý và đối chiếu đề tài',
              3 => 'Quản lý đề tài cá nhân',
              4 => 'Lập kế hoạch và theo dõi tiến độ',
              6 => 'Xét duyệt đề xuất bổ sung đồ án',
              7 => 'Tạo và cấp lại mật khẩu tài khoản',
              _ => 'Thông tin tài khoản cá nhân',
            },
            icon: item.activeIcon,
            targetIndex: item.targetIndex,
          ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Truy cập nhanh',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 960
                ? 3
                : (constraints.maxWidth >= 600 ? 2 : 1);

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allQuickModules.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: 96,
              ),
              itemBuilder: (context, index) {
                final module = allQuickModules[index];
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    key: ValueKey('quick_access_${module.targetIndex}'),
                    onTap: () => _onNavDestinationSelected(module.targetIndex),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 12.0,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              module.icon,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  module.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  module.subtitle,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildRoleRestrictedPlaceholder(String name) =>
      Center(child: Text('Không có quyền truy cập $name'));
  Widget _buildProfileTab() => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SizedBox(
          width: double.infinity,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(child: Icon(Icons.person_outline)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  ListTile(title: const Text('Email'), subtitle: Text(_email)),
                  ListTile(
                    title: const Text('Vai trò'),
                    subtitle: Text(_roleLabel),
                  ),
                  if (_currentRole == 'student') ...[
                    ListTile(
                      title: const Text('Mã sinh viên'),
                      subtitle: Text(
                        _userProfile?['student_code']?.toString() ?? '—',
                      ),
                    ),
                    ListTile(
                      title: const Text('Lớp'),
                      subtitle: Text(
                        _userProfile?['class_name']?.toString() ?? '—',
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ChangePasswordScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.lock_outline),
                        label: const Text('Đổi mật khẩu'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isLoggingOut ? null : _handleSignOut,
                        icon: const Icon(Icons.logout),
                        label: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _buildCurrentView() {
    final role = _currentRole;
    final isStudent = role == 'student';

    switch (_selectedIndex) {
      case 0:
        return _buildOverviewTab();
      case 1:
        if (role == 'lecturer' || role == 'admin') {
          return ProjectRepositoryScreen(
            key: ValueKey('repo_all_$role'),
            userRole: role,
          );
        }
        if (role == 'student') {
          return ProjectRepositoryScreen(
            key: const ValueKey('repo_student'),
            userRole: role,
          );
        }
        return _buildRoleRestrictedPlaceholder('Kho đồ án');
      case 2:
        if (!isStudent) {
          return _buildRoleRestrictedPlaceholder('AI gợi ý & đối chiếu đề tài');
        }
        return const ModulePlaceholderScreen(
          moduleTitle: 'AI gợi ý & đối chiếu đề tài',
          assignee: 'TV3 – Trần Đức Trung',
          description:
              'Phân tích định hướng, nguyện vọng của sinh viên để đề xuất 3-5 đề tài phù hợp. '
              'Hệ thống tự động đối chiếu với dữ liệu kho đồ án đã duyệt để hạn chế trùng lặp ý tưởng.',
          icon: Icons.auto_awesome_rounded,
        );
      case 3:
        if (!isStudent) {
          return _buildRoleRestrictedPlaceholder('Đề tài cá nhân');
        }
        return const PersonalTopicsScreen();
      case 4:
        if (!isStudent) {
          return _buildRoleRestrictedPlaceholder(
            'Kế hoạch & tiến độ thực hiện',
          );
        }
        return const PlanningTabScreen();
      case 6:
        if (role != 'admin' && role != 'lecturer') {
          return _buildOverviewTab();
        }
        return ProjectApprovalScreen(
          key: ValueKey('approval_$role'),
          userRole: role,
        );
      case 7:
        return role == 'admin'
            ? const ManageAccountsScreen()
            : _buildOverviewTab();
      case 5:
        return _buildProfileTab();
      default:
        return _buildOverviewTab();
    }
  }
}

class _QuickAccessItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final int targetIndex;

  _QuickAccessItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.targetIndex,
  });
}
