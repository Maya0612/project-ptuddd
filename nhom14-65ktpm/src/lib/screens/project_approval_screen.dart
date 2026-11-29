import 'package:flutter/material.dart';

import '../core/supabase_config.dart';
import '../core/theme/app_theme.dart';
import '../models/field_model.dart';
import '../models/personal_topic_model.dart';
import '../models/project_model.dart';
import '../services/personal_topic_service.dart';
import '../services/project_repository_service.dart';
import '../widgets/project_approval_widgets.dart';
import 'project_detail_screen.dart';

class _ApprovalProposalItem {
  const _ApprovalProposalItem({
    required this.id,
    this.studentCode,
    this.studentName,
    this.className,
    required this.title,
    this.supervisorName,
    this.supervisorId,
    this.departmentName,
    this.fieldId,
    this.technologies = const [],
    this.year,
    required this.status,
    this.rejectionReason,
    required this.isPendingLecturer,
    required this.isPendingAdmin,
    required this.isPublished,
    required this.original,
  });

  final String id;
  final String? studentCode;
  final String? studentName;
  final String? className;
  final String title;
  final String? supervisorName;
  final String? supervisorId;
  final String? departmentName;
  final String? fieldId;
  final List<String> technologies;
  final int? year;
  final String status;
  final String? rejectionReason;
  final bool isPendingLecturer;
  final bool isPendingAdmin;
  final bool isPublished;
  final Object original;

  factory _ApprovalProposalItem.fromProject(ProjectModel p) =>
      _ApprovalProposalItem(
        id: p.id,
        studentCode: p.studentCode,
        studentName: p.studentName,
        className: p.className,
        title: p.title,
        supervisorName: p.supervisorName,
        supervisorId: p.supervisorId,
        departmentName: p.departmentName,
        fieldId: p.fieldId,
        technologies: p.technologies,
        year: p.year,
        status: p.status,
        rejectionReason: p.rejectionReason,
        isPendingLecturer: p.isPendingLecturer,
        isPendingAdmin: p.isPendingAdmin,
        isPublished: p.isPublished,
        original: p,
      );

  factory _ApprovalProposalItem.fromTopic(TopicReviewItem t) =>
      _ApprovalProposalItem(
        id: t.id,
        studentCode: t.studentCode,
        studentName: t.fullName,
        className: t.className,
        title: t.title,
        supervisorName: t.lecturerName,
        supervisorId: t.lecturerId,
        departmentName: '—',
        fieldId: t.fieldId,
        technologies: t.technologies,
        year: t.submittedAt?.year,
        status: t.approvalStatus,
        rejectionReason: null,
        isPendingLecturer: t.isPendingLecturer,
        isPendingAdmin: t.isPendingAdmin,
        isPublished: false,
        original: t,
      );
}

/// Màn hình riêng cho chức năng "Duyệt đề xuất" của giảng viên / quản trị viên.
class ProjectApprovalScreen extends StatefulWidget {
  const ProjectApprovalScreen({
    super.key,
    this.userRole,
    this.service,
    this.topicService,
  });

  /// Vai trò người dùng ('lecturer', 'admin').
  /// Nếu bỏ trống, màn hình sẽ tự truy vấn bảng `profiles`.
  final String? userRole;
  final ProjectRepositoryService? service;
  final PersonalTopicService? topicService;

  @override
  State<ProjectApprovalScreen> createState() => _ProjectApprovalScreenState();
}

class _ProjectApprovalScreenState extends State<ProjectApprovalScreen> {
  late final ProjectRepositoryService? _repoService = widget.service;
  late final PersonalTopicService _topicService =
      widget.topicService ?? PersonalTopicService();
  final TextEditingController _searchController = TextEditingController();

  static const int _pageSize = 10;

  String? _role;
  bool _isLoading = true;
  String? _errorMessage;

  List<FieldModel> _fields = [];
  List<_ApprovalProposalItem> _proposals = [];
  final Set<String> _reviewingProjectIds = {};

  String _searchQuery = '';
  String? _selectedStatus;
  String? _selectedFieldId;
  int? _selectedYear;
  String? _selectedTechnology;
  int _currentPage = 1;

  bool get _isManager => _role == 'lecturer' || _role == 'admin';
  bool get _isAdmin => _role == 'admin';
  bool get _isLecturer => _role == 'lecturer';

  String? get _currentUserId {
    if (!SupabaseConfig.isInitialized) return null;
    return supabase.auth.currentUser?.id;
  }

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  @override
  void didUpdateWidget(covariant ProjectApprovalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userRole != widget.userRole) {
      _currentPage = 1;
      _initScreen();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initScreen() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final resolvedRole = await _resolveUserRole();
      if (!mounted) return;

      if (resolvedRole != 'lecturer' && resolvedRole != 'admin') {
        setState(() {
          _role = resolvedRole;
          _isLoading = false;
          _errorMessage =
              'Tài khoản hiện tại không có quyền duyệt đề xuất đồ án.';
        });
        return;
      }

      setState(() => _role = resolvedRole);
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể khởi tạo màn hình duyệt đề xuất: $e';
      });
    }
  }

  Future<String?> _resolveUserRole() async {
    final provided = widget.userRole?.trim().toLowerCase();
    if (provided == 'student' ||
        provided == 'lecturer' ||
        provided == 'admin') {
      return provided;
    }

    if (!SupabaseConfig.isInitialized) return null;
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final profile = await supabase
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

    final role = (profile['role'] as String?)?.trim().toLowerCase();
    if (role == 'student' || role == 'lecturer' || role == 'admin') {
      return role;
    }
    return null;
  }

  Future<void> _loadData() async {
    if (!_isManager) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      List<FieldModel> fields = [];
      if (_repoService != null) {
        try {
          fields = await _repoService.fetchFields();
        } catch (_) {}
      }

      final List<_ApprovalProposalItem> proposals = [];

      if (_repoService != null && widget.topicService == null) {
        final projects = await _repoService.fetchProjectsForManager();
        for (final p in projects) {
          proposals.add(_ApprovalProposalItem.fromProject(p));
        }
      } else {
        final queue = await _topicService.getTopicReviewQueue();
        for (final item in queue) {
          proposals.add(_ApprovalProposalItem.fromTopic(item));
        }
      }

      if (!mounted) return;
      setState(() {
        _fields = fields;
        _proposals = proposals;
        _sanitizeSelectedFilters();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = '$e';
      });
    }
  }

  void _sanitizeSelectedFilters() {
    if (_selectedFieldId != null &&
        !_fields.any((f) => f.id == _selectedFieldId)) {
      _selectedFieldId = null;
    }
    if (_selectedYear != null && !_availableYears.contains(_selectedYear)) {
      _selectedYear = null;
    }
    if (_selectedTechnology != null &&
        !_availableTechnologies.contains(_selectedTechnology)) {
      _selectedTechnology = null;
    }
  }

  List<int> get _availableYears {
    final years = _proposals
        .map((p) => p.year)
        .whereType<int>()
        .toSet()
        .toList();
    years.sort((a, b) => b.compareTo(a));
    return years;
  }

  List<String> get _availableTechnologies {
    final techs = <String>{};
    for (final project in _proposals) {
      for (final tech in project.technologies) {
        final trimmed = tech.trim();
        if (trimmed.isNotEmpty) {
          techs.add(trimmed);
        }
      }
    }
    final sorted = techs.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  bool get _hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedStatus != null ||
      _selectedFieldId != null ||
      _selectedYear != null ||
      _selectedTechnology != null;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedStatus = null;
      _selectedFieldId = null;
      _selectedYear = null;
      _selectedTechnology = null;
      _currentPage = 1;
    });
  }

  List<_ApprovalProposalItem> get _filteredProjects {
    final query = _searchQuery.trim().toLowerCase();

    return _proposals.where((project) {
      // Màn hình Duyệt đề xuất chỉ hiển thị các đề xuất (loại bỏ đồ án kho đã công bố)
      if (project.isPublished) {
        return false;
      }
      if (_isLecturer &&
          project.original is ProjectModel &&
          (_currentUserId == null || project.supervisorId != _currentUserId)) {
        return false;
      }
      if (_selectedStatus != null && project.status != _selectedStatus) {
        return false;
      }
      if (_selectedFieldId != null && project.fieldId != _selectedFieldId) {
        return false;
      }
      if (_selectedYear != null && project.year != _selectedYear) {
        return false;
      }
      if (_selectedTechnology != null &&
          !project.technologies.any(
            (t) => t.toLowerCase() == _selectedTechnology!.toLowerCase(),
          )) {
        return false;
      }
      if (query.isNotEmpty) {
        final searchableFields = [
          project.title,
          project.studentCode ?? '',
          project.studentName ?? '',
          project.className ?? '',
          project.supervisorName ?? '',
          project.departmentName ?? '',
          project.rejectionReason ?? '',
          ...project.technologies,
        ];
        final hasMatch = searchableFields.any(
          (value) => value.toLowerCase().contains(query),
        );
        if (!hasMatch) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  ({int currentPage, int totalPages, List<_ApprovalProposalItem> items})
  _paginateProjects(List<_ApprovalProposalItem> filteredList) {
    final totalPages = (filteredList.length / _pageSize).ceil().clamp(
      1,
      999999,
    );
    final currentPage = _currentPage.clamp(1, totalPages);

    if (_currentPage > totalPages) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentPage > totalPages) {
          setState(() => _currentPage = totalPages);
        }
      });
    }

    final pagedItems = filteredList
        .skip((currentPage - 1) * _pageSize)
        .take(_pageSize)
        .toList();

    return (
      currentPage: currentPage,
      totalPages: totalPages,
      items: pagedItems,
    );
  }

  Future<void> _openProjectDetail(_ApprovalProposalItem project) async {
    final role = _role;
    if (role == null) return;

    if (project.original is ProjectModel) {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ProjectDetailScreen(
            project: project.original as ProjectModel,
            userRole: role,
            fields: _fields,
            service: _repoService,
          ),
        ),
      );

      if (changed == true && mounted) {
        await _loadData();
      }
    } else {
      final topic = project.original as TopicReviewItem;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(topic.title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sinh viên: ${topic.fullName} (${topic.studentCode ?? '—'} - ${topic.className ?? '—'})',
                ),
                const SizedBox(height: 6),
                Text('Giảng viên HD: ${topic.lecturerName ?? '—'}'),
                const SizedBox(height: 10),
                if (topic.objective != null) ...[
                  const Text(
                    'Mục tiêu:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(topic.objective!),
                  const SizedBox(height: 8),
                ],
                if (topic.approach != null) ...[
                  const Text(
                    'Hướng tiếp cận:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(topic.approach!),
                  const SizedBox(height: 8),
                ],
                if (topic.technologies.isNotEmpty) ...[
                  const Text(
                    'Công nghệ:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(topic.technologies.join(', ')),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _handleReviewProposal(
    _ApprovalProposalItem project, {
    required bool approve,
    required bool isLevel1,
  }) async {
    if (_reviewingProjectIds.contains(project.id)) return;

    String? reason;
    if (approve) {
      final confirmed = await showApproveProposalDialog(
        context,
        title: project.title,
        isLevel1: isLevel1,
      );
      if (!confirmed || !mounted) return;
    } else {
      reason = await showRejectReasonDialog(context, title: project.title);
      if (reason == null || !mounted) return;
    }

    setState(() => _reviewingProjectIds.add(project.id));
    try {
      if (project.original is TopicReviewItem) {
        if (isLevel1) {
          await _topicService.reviewTopicAsLecturer(
            topicId: project.id,
            approve: approve,
            rejectionReason: reason,
          );
        } else {
          await _topicService.reviewTopicAsAdmin(
            topicId: project.id,
            approve: approve,
            rejectionReason: reason,
          );
        }
      } else {
        if (isLevel1) {
          await _repoService!.reviewProposalLevel1(
            projectId: project.id,
            approve: approve,
            reason: reason,
          );
        } else {
          await _repoService!.reviewProposalLevel2(
            projectId: project.id,
            approve: approve,
            reason: reason,
          );
        }
      }
      if (!mounted) return;
      _showSnackBar(
        approve
            ? (isLevel1
                  ? 'Đã duyệt Cấp 1 và chuyển lên Admin.'
                  : 'Đã duyệt đề xuất đồ án thành công.')
            : 'Đã từ chối đề xuất đồ án.',
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('$e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _reviewingProjectIds.remove(project.id));
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(),
          if (_isManager) _buildSearchAndFilterBar(),
          Expanded(child: _buildBodyContent()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.fact_check_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Duyệt đề xuất',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Xem xét, phê duyệt hoặc từ chối các đề xuất đồ án trong hệ thống',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _isLoading || !_isManager ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    final years = _availableYears;
    final technologies = _availableTechnologies;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() {
              _searchQuery = value;
              _currentPage = 1;
            }),
            decoration: InputDecoration(
              hintText:
                  'Tìm theo tên đề tài, mã SV, họ tên, GVHD hoặc công nghệ...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa từ khóa',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _currentPage = 1;
                        });
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 195,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('status_$_selectedStatus'),
                  initialValue: _selectedStatus,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Trạng thái',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tất cả'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'pending_lecturer',
                      child: Text('Chờ GV duyệt'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'pending_admin',
                      child: Text('Chờ Admin duyệt'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'approved',
                      child: Text('Đã duyệt'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'rejected_lecturer',
                      child: Text('GV từ chối'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'rejected_admin',
                      child: Text('Admin từ chối'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedStatus = value;
                    _currentPage = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('field_$_selectedFieldId'),
                  initialValue: _selectedFieldId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lĩnh vực',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tất cả lĩnh vực'),
                    ),
                    ..._fields.map(
                      (field) => DropdownMenuItem<String?>(
                        value: field.id,
                        child: Text(
                          field.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedFieldId = value;
                    _currentPage = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<int?>(
                  key: ValueKey('year_$_selectedYear'),
                  initialValue: _selectedYear,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Năm thực hiện',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tất cả năm'),
                    ),
                    ...years.map(
                      (year) => DropdownMenuItem<int?>(
                        value: year,
                        child: Text('$year'),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedYear = value;
                    _currentPage = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('tech_$_selectedTechnology'),
                  initialValue: _selectedTechnology,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Công nghệ',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tất cả công nghệ'),
                    ),
                    ...technologies.map(
                      (tech) => DropdownMenuItem<String?>(
                        value: tech,
                        child: Text(tech, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedTechnology = value;
                    _currentPage = 1;
                  }),
                ),
              ),
              if (_hasActiveFilters)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Xóa lọc'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.danger,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isManager ? _loadData : _initScreen,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final projects = _filteredProjects;
    final page = _paginateProjects(projects);
    final pagedProjects = page.items;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (projects.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      size: 48,
                      color: AppColors.secondary.withValues(alpha: 0.9),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Không có đề xuất đồ án nào phù hợp.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_hasActiveFilters) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _clearFilters,
                        child: const Text('Xóa bộ lọc hiện tại'),
                      ),
                    ],
                  ],
                ),
              )
            else ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  child: Table(
                    border: TableBorder.all(color: AppColors.border, width: 1),
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: const {
                      0: FixedColumnWidth(50),
                      1: FixedColumnWidth(130),
                      2: FixedColumnWidth(170),
                      3: FixedColumnWidth(90),
                      4: FixedColumnWidth(300),
                      5: FixedColumnWidth(180),
                      6: FixedColumnWidth(170),
                      7: FixedColumnWidth(155),
                      8: FixedColumnWidth(230),
                      9: FixedColumnWidth(230),
                    },
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                        ),
                        children: [
                          _buildTableHeaderCell('TT'),
                          _buildTableHeaderCell('Mã sinh viên'),
                          _buildTableHeaderCell('Họ và tên'),
                          _buildTableHeaderCell('Lớp'),
                          _buildTableHeaderCell('Tên đề tài'),
                          _buildTableHeaderCell('Giáo viên hướng dẫn'),
                          _buildTableHeaderCell('Bộ môn'),
                          _buildTableHeaderCell('Trạng thái'),
                          _buildTableHeaderCell('Lý do từ chối'),
                          _buildTableHeaderCell('Thao tác'),
                        ],
                      ),
                      for (var i = 0; i < pagedProjects.length; i++)
                        _buildProjectTableRow(
                          index: i,
                          currentPage: page.currentPage,
                          project: pagedProjects[i],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildPaginationBar(
                currentPage: page.currentPage,
                totalPages: page.totalPages,
                totalItems: projects.length,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeaderCell(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.deep,
        ),
      ),
    );
  }

  TableRow _buildProjectTableRow({
    required int index,
    required int currentPage,
    required _ApprovalProposalItem project,
  }) {
    final rowNumber = (currentPage - 1) * _pageSize + index + 1;
    final isReviewing = _reviewingProjectIds.contains(project.id);
    final canReviewLevel1 =
        _isLecturer &&
        project.isPendingLecturer &&
        (project.original is TopicReviewItem ||
            (_currentUserId != null && project.supervisorId == _currentUserId));
    final canReviewLevel2 = _isAdmin && project.isPendingAdmin;

    void handleTap() => _openProjectDetail(project);

    return TableRow(
      children: [
        _buildTableDataCell(
          text: '$rowNumber',
          textAlign: TextAlign.center,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.studentCode),
          textAlign: TextAlign.center,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.studentName),
          textAlign: TextAlign.left,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.className),
          textAlign: TextAlign.center,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: project.title,
          textAlign: TextAlign.left,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.supervisorName),
          textAlign: TextAlign.center,
          onTap: handleTap,
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.departmentName),
          textAlign: TextAlign.center,
          onTap: handleTap,
        ),
        TableRowInkWell(
          onTap: handleTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Center(child: ProposalStatusBadge(status: project.status)),
          ),
        ),
        _buildTableDataCell(
          text: _displayCellValue(project.rejectionReason),
          textAlign: TextAlign.left,
          onTap: handleTap,
        ),
        TableRowInkWell(
          onTap: handleTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Center(
              child: (canReviewLevel1 || canReviewLevel2)
                  ? ApprovalActionButtons(
                      isReviewing: isReviewing,
                      onApprove: () => _handleReviewProposal(
                        project,
                        approve: true,
                        isLevel1: canReviewLevel1,
                      ),
                      onReject: () => _handleReviewProposal(
                        project,
                        approve: false,
                        isLevel1: canReviewLevel1,
                      ),
                    )
                  : TextButton.icon(
                      onPressed: handleTap,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text(
                        'Xem chi tiết',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTableDataCell({
    required String text,
    required TextAlign textAlign,
    required VoidCallback onTap,
  }) {
    return TableRowInkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Text(
          text,
          textAlign: textAlign,
          softWrap: true,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textPrimary,
            height: 1.35,
          ),
        ),
      ),
    );
  }

  String _displayCellValue(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return '-';
    }
    return trimmed;
  }

  Widget _buildPaginationBar({
    required int currentPage,
    required int totalPages,
    required int totalItems,
  }) {
    if (totalItems <= 0) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            _buildPageNavButton(
              label: 'Trang trước',
              icon: Icons.chevron_left_rounded,
              iconLeading: true,
              enabled: currentPage > 1,
              onPressed: () => setState(() => _currentPage = currentPage - 1),
            ),
            Text(
              'Trang $currentPage / $totalPages (Tổng $totalItems đồ án)',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.deep,
              ),
            ),
            _buildPageNavButton(
              label: 'Trang sau',
              icon: Icons.chevron_right_rounded,
              iconLeading: false,
              enabled: currentPage < totalPages,
              onPressed: () => setState(() => _currentPage = currentPage + 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageNavButton({
    required String label,
    required IconData icon,
    required bool iconLeading,
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    final textWidget = Text(
      label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
    final iconWidget = Icon(icon, size: 18);

    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.textSecondary.withValues(
          alpha: 0.45,
        ),
        backgroundColor: AppColors.primaryLight.withValues(alpha: 0.5),
        disabledBackgroundColor: AppColors.background,
        side: BorderSide(
          color: enabled ? AppColors.secondary : AppColors.border,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconLeading
            ? [iconWidget, const SizedBox(width: 2), textWidget]
            : [textWidget, const SizedBox(width: 2), iconWidget],
      ),
    );
  }
}
