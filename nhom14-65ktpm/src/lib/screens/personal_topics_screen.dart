import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/personal_topic_model.dart';
import '../services/personal_topic_service.dart';

class PersonalTopicsScreen extends StatefulWidget {
  const PersonalTopicsScreen({super.key});

  @override
  State<PersonalTopicsScreen> createState() => _PersonalTopicsScreenState();
}

class _PersonalTopicsScreenState extends State<PersonalTopicsScreen> {
  final PersonalTopicService _service = PersonalTopicService();
  List<PersonalTopic> _topics = [];
  List<FieldItem> _fields = [];
  List<LecturerItem> _lecturers = [];
  StudentProfileInfo? _studentProfile;
  bool _isLoading = true;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final topicsData = await _service.fetchPersonalTopics();
      final fieldsData = await _service.fetchFields();
      final profileData = await _service.fetchCurrentStudentProfile();
      List<LecturerItem> lecturersData = [];
      try {
        lecturersData = await _service.fetchAvailableLecturers();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _topics = topicsData;
        _fields = fieldsData;
        _studentProfile = profileData;
        _lecturers = lecturersData;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('Lỗi tải dữ liệu: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  List<PersonalTopic> get _filteredTopics {
    if (_selectedFilter == 'all') return _topics;
    if (_selectedFilter == 'pending') {
      return _topics
          .where(
            (t) =>
                t.approvalStatus == 'pending_lecturer' ||
                t.approvalStatus == 'pending_admin',
          )
          .toList();
    }
    if (_selectedFilter == 'rejected') {
      return _topics.where((t) => t.isRejected).toList();
    }
    return _topics.where((t) => t.approvalStatus == _selectedFilter).toList();
  }

  Color _getApprovalColor(String approvalStatus) {
    switch (approvalStatus) {
      case 'pending_lecturer':
      case 'pending_admin':
        return Colors.orange.shade800;
      case 'rejected_lecturer':
      case 'rejected_admin':
        return Colors.red.shade700;
      case 'approved':
        return Colors.green.shade700;
      case 'draft':
      default:
        return Colors.blueGrey.shade700;
    }
  }

  Color _getProgressColor(String status) {
    switch (status) {
      case 'preparing':
        return Colors.amber.shade800;
      case 'in_progress':
        return Colors.blue.shade700;
      case 'completed':
        return Colors.teal.shade700;
      case 'exploring':
      default:
        return Colors.indigo.shade600;
    }
  }

  String _getLecturerNameById(String? lecturerId) {
    if (lecturerId == null) return 'Chưa chọn';
    final found = _lecturers.where((l) => l.id == lecturerId).toList();
    if (found.isNotEmpty) return found.first.fullName;
    return 'Giảng viên hướng dẫn';
  }

  String _inferDepartmentFromClass(String className) {
    final upper = className.toUpperCase();
    if (upper.contains('KTPM')) return 'Kỹ thuật phần mềm';
    if (upper.contains('CNTT')) return 'Công nghệ thông tin';
    if (upper.contains('ANM')) return 'An toàn thông tin / An ninh mạng';
    if (upper.contains('HTTT')) return 'Hệ thống thông tin';
    if (upper.contains('TTNT')) return 'Trí tuệ nhân tạo';
    return 'Công nghệ thông tin';
  }

  // M4-01 & M4-05: Form Tạo mới / Chỉnh sửa đề tài cá nhân
  void _openTopicForm({PersonalTopic? existingTopic}) {
    final isEditing = existingTopic != null;
    final titleCtrl = TextEditingController(text: existingTopic?.title ?? '');
    final objCtrl = TextEditingController(text: existingTopic?.objective ?? '');
    final approachCtrl = TextEditingController(
      text: existingTopic?.approach ?? '',
    );
    final techCtrl = TextEditingController(
      text: existingTopic?.technologies.join(', ') ?? '',
    );

    String? selectedFieldId = existingTopic?.fieldId;
    if (selectedFieldId != null &&
        !_fields.any((f) => f.id == selectedFieldId)) {
      selectedFieldId = null;
    }
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isEditing
                                ? 'Chỉnh sửa đề tài cá nhân'
                                : 'Thêm đề tài cá nhân mới',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên đề tài *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Vui lòng nhập tên đề tài'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      if (_fields.isNotEmpty) ...[
                        DropdownButtonFormField<String?>(
                          initialValue: selectedFieldId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Lĩnh vực nghiên cứu',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('-- Chọn lĩnh vực đề tài --'),
                            ),
                            ..._fields.map(
                              (f) => DropdownMenuItem<String?>(
                                value: f.id,
                                child: Text(
                                  f.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setModalState(() => selectedFieldId = val),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: objCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Mô tả & Mục tiêu đề tài',
                          hintText: 'Trình bày bối cảnh, mục tiêu và phạm vi bài toán...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: approachCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Hướng tiếp cận / triển khai',
                          hintText: 'Kiến trúc hệ thống, thuật toán hoặc phương pháp thực hiện...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: techCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Công nghệ sử dụng (cách nhau dấu phẩy)',
                          hintText: 'VD: Flutter, Supabase, RAG, Python',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => isSaving = true);
                                  try {
                                    final userId = Supabase
                                        .instance
                                        .client
                                        .auth
                                        .currentUser!
                                        .id;
                                    final parsedTechs = techCtrl.text
                                        .split(',')
                                        .map((e) => e.trim())
                                        .where((e) => e.isNotEmpty)
                                        .toList();
                                    final topicData = PersonalTopic(
                                      id: existingTopic?.id,
                                      userId: userId,
                                      fieldId: selectedFieldId,
                                      title: titleCtrl.text.trim(),
                                      objective: objCtrl.text.trim().isEmpty
                                          ? null
                                          : objCtrl.text.trim(),
                                      approach: approachCtrl.text.trim().isEmpty
                                          ? null
                                          : approachCtrl.text.trim(),
                                      technologies: parsedTechs,
                                      source: existingTopic?.source ?? 'manual',
                                    );
                                    if (isEditing) {
                                      await _service.updateTopicContent(
                                        topicData,
                                      );
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      _showSnackBar(
                                        'Đã cập nhật nội dung đề tài!',
                                      );
                                    } else {
                                      await _service.createTopic(topicData);
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      _showSnackBar(
                                        'Đã lưu bản nháp đề tài mới!',
                                      );
                                    }
                                    _loadInitialData();
                                  } catch (e) {
                                    setModalState(() => isSaving = false);
                                    _showSnackBar(
                                      'Lỗi lưu đề tài: $e',
                                      isError: true,
                                    );
                                  }
                                },
                          child: isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isEditing
                                      ? 'Lưu thay đổi'
                                      : 'Lưu đề tài nháp',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // M4-07 & M4-10: Form Đề xuất đề tài làm đồ án (3 Section chuẩn mẫu nhóm trưởng)
  void _openProposalSubmissionSheet(PersonalTopic topic) {
    final activeTopic = _topics
        .where(
          (t) =>
              t.approvalStatus == 'pending_lecturer' ||
              t.approvalStatus == 'pending_admin' ||
              t.approvalStatus == 'approved',
        )
        .firstOrNull;
    if (activeTopic != null && activeTopic.id != topic.id) {
      _showSnackBar(
        'Mỗi sinh viên chỉ có tối đa 1 đề tài đang xét duyệt hoặc đã phê duyệt. Bạn đã có đề tài "${activeTopic.title}" đang xử lý.',
        isError: true,
      );
      return;
    }
    final currentUser = Supabase.instance.client.auth.currentUser;
    final mssvCtrl = TextEditingController(
      text: _studentProfile?.studentCode ?? '',
    );
    final nameCtrl = TextEditingController(
      text: _studentProfile?.fullName.isNotEmpty == true
          ? _studentProfile!.fullName
          : (currentUser?.email?.split('@').first ?? ''),
    );
    final classCtrl = TextEditingController(
      text: _studentProfile?.className ?? '65KTPM',
    );
    String selectedDepartment = _studentProfile?.department?.isNotEmpty == true
        ? _studentProfile!.department!
        : _inferDepartmentFromClass(classCtrl.text);
    final titleCtrl = TextEditingController(text: topic.title);
    final yearCtrl = TextEditingController(
      text: DateTime.now().year.toString(),
    );
    final objCtrl = TextEditingController(text: topic.objective ?? '');
    final approachCtrl = TextEditingController(text: topic.approach ?? '');
    final techCtrl = TextEditingController(text: topic.technologies.join(', '));
    String? selectedFieldId = topic.fieldId;
    if (selectedFieldId != null &&
        !_fields.any((f) => f.id == selectedFieldId)) {
      selectedFieldId = null;
    }
    String? selectedLecturerId = topic.lecturerId;
    if (selectedLecturerId != null &&
        !_lecturers.any((l) => l.id == selectedLecturerId)) {
      selectedLecturerId = null;
    }
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Gửi đề xuất đề tài làm đồ án',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeader('1', 'THÔNG TIN SINH VIÊN & BỘ MÔN'),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: mssvCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Mã sinh viên *',
                                hintText: 'VD: 2251061815',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Vui lòng nhập mã sinh viên'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Họ và tên *',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Vui lòng nhập họ tên'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: classCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Lớp *',
                                      hintText: 'VD: 65KTPM1',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    onChanged: (val) {
                                      setModalState(() {
                                        selectedDepartment =
                                            _inferDepartmentFromClass(val);
                                      });
                                    },
                                    validator: (val) =>
                                        (val == null || val.trim().isEmpty)
                                        ? 'Nhập lớp'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField(
                                    initialValue: selectedDepartment,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Bộ môn *',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'Kỹ thuật phần mềm',
                                        child: Text('Kỹ thuật phần mềm'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Công nghệ thông tin',
                                        child: Text('Công nghệ thông tin'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Hệ thống thông tin',
                                        child: Text('Hệ thống thông tin'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Trí tuệ nhân tạo',
                                        child: Text('Trí tuệ nhân tạo'),
                                      ),
                                      DropdownMenuItem(
                                        value:
                                            'An toàn thông tin / An ninh mạng',
                                        child: Text('An ninh mạng'),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setModalState(
                                          () => selectedDepartment = val,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            _sectionHeader('2', 'GIẢNG VIÊN HƯỚNG DẪN'),
                            const SizedBox(height: 10),
                            DropdownButtonFormField(
                              initialValue: selectedLecturerId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Chọn giảng viên hướng dẫn *',
                                prefixIcon: Icon(Icons.person_search),
                                border: OutlineInputBorder(),
                              ),
                              items: _lecturers
                                  .map(
                                    (gv) => DropdownMenuItem(
                                      value: gv.id,
                                      child: Text(
                                        gv.fullName,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setModalState(() => selectedLecturerId = val),
                              validator: (val) => val == null
                                  ? 'Vui lòng chọn giảng viên hướng dẫn'
                                  : null,
                            ),
                            if (_lecturers.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Chưa có danh sách giảng viên trên hệ thống hoặc tài khoản cần đổi mật khẩu lần đầu.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                            _sectionHeader('3', 'THÔNG TIN ĐỀ TÀI'),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: titleCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Tên đề tài *',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Vui lòng nhập tên đề tài'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: yearCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Năm thực hiện *',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: selectedFieldId,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Lĩnh vực',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('-- Chọn lĩnh vực --'),
                                      ),
                                      ..._fields.map(
                                        (f) => DropdownMenuItem<String?>(
                                          value: f.id,
                                          child: Text(
                                            f.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) => setModalState(
                                      () => selectedFieldId = val,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: techCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Công nghệ sử dụng',
                                hintText: 'VD: Flutter, Supabase, RAG...',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: objCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Mô tả & Mục tiêu đề tài',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: approachCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Hướng tiếp cận',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(ctx),
                            child: const Text('Hủy'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    setModalState(() => isSubmitting = true);
                                    try {
                                      final parsedTechs = techCtrl.text
                                          .split(',')
                                          .map((e) => e.trim())
                                          .where((e) => e.isNotEmpty)
                                          .toList();
                                      final updatedTopic = PersonalTopic(
                                        id: topic.id,
                                        userId: topic.userId,
                                        fieldId: selectedFieldId,
                                        title: titleCtrl.text.trim(),
                                        objective: objCtrl.text.trim().isEmpty
                                            ? null
                                            : objCtrl.text.trim(),
                                        approach:
                                            approachCtrl.text.trim().isEmpty
                                            ? null
                                            : approachCtrl.text.trim(),
                                        technologies: parsedTechs,
                                        source: topic.source,
                                      );
                                      await _service.updateTopicContent(
                                        updatedTopic,
                                      );
                                      await _service.submitTopicForApproval(
                                        topicId: topic.id!,
                                        lecturerId: selectedLecturerId!,
                                      );
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      _showSnackBar(
                                        'Đã gửi đề xuất đề tài tới giảng viên hướng dẫn!',
                                      );
                                      _loadInitialData();
                                    } catch (e) {
                                      setModalState(() => isSubmitting = false);
                                      _showSnackBar(
                                        'Lỗi gửi đề xuất: $e',
                                        isError: true,
                                      );
                                    }
                                  },
                            icon: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check),
                            label: Text(
                              topic.isRejected
                                  ? 'Gửi xét duyệt lại'
                                  : 'Gửi đề xuất',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionHeader(String number, String title) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // M4-11: Cập nhật tiến độ thực hiện (chỉ dành cho đề tài đã duyệt)
  void _openProgressDialog(PersonalTopic topic) {
    String selectedProgress = topic.status;
    bool isSaving = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Cập nhật tiến độ thực hiện'),
            content: DropdownButtonFormField(
              initialValue: selectedProgress,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Giai đoạn thực hiện',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'exploring',
                  child: Text('Đang tìm hiểu'),
                ),
                DropdownMenuItem(
                  value: 'preparing',
                  child: Text('Đang chuẩn bị'),
                ),
                DropdownMenuItem(
                  value: 'in_progress',
                  child: Text('Đang thực hiện'),
                ),
                DropdownMenuItem(value: 'completed', child: Text('Hoàn thành')),
              ],
              onChanged: (val) {
                if (val != null) setDialogState(() => selectedProgress = val);
              },
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() => isSaving = true);
                        try {
                          await _service.updateTopicProgress(
                            topic.id!,
                            selectedProgress,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _showSnackBar('Đã cập nhật tiến độ thực hiện!');
                          _loadInitialData();
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          _showSnackBar(
                            'Lỗi cập nhật tiến độ: $e',
                            isError: true,
                          );
                        }
                      },
                child: const Text('Lưu tiến độ'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future _confirmDelete(PersonalTopic topic) async {
    final confirmed = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa đề tài?'),
        content: Text('Bạn có chắc muốn xóa đề tài "${topic.title}" không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true && topic.id != null) {
      try {
        await _service.deleteTopic(topic.id!);
        _showSnackBar('Đã xóa đề tài');
        _loadInitialData();
      } catch (e) {
        _showSnackBar('Không thể xóa đề tài: $e', isError: true);
      }
    }
  }

  // M4-04 & M4-08 & M4-09: Xem chi tiết đề tài
  void _showTopicDetail(PersonalTopic topic) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(topic.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('Trạng thái xét duyệt:', topic.approvalStatusLabel),
              if (topic.lecturerId != null)
                _detailRow(
                  'Giảng viên hướng dẫn:',
                  _getLecturerNameById(topic.lecturerId),
                ),
              if (topic.isRejected && topic.activeRejectionReason != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10, top: 4),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.approvalStatus == 'rejected_lecturer'
                            ? 'Lý do giảng viên từ chối:'
                            : 'Lý do Admin từ chối:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        topic.activeRejectionReason!,
                        style: TextStyle(
                          color: Colors.red.shade900,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              if (topic.canUpdateProgress)
                _detailRow('Tiến độ thực hiện:', topic.statusLabel),
              _detailRow(
                'Nguồn tạo:',
                topic.source == 'ai' ? 'Gợi ý từ AI' : 'Tạo thủ công',
              ),
              if (topic.fieldName != null)
                _detailRow('Lĩnh vực:', topic.fieldName!),
              if (topic.objective != null)
                _detailRow('Mục tiêu:', topic.objective!),
              if (topic.approach != null)
                _detailRow('Hướng tiếp cận:', topic.approach!),
              if (topic.technologies.isNotEmpty)
                _detailRow('Công nghệ:', topic.technologies.join(', ')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          if (topic.canEditContent)
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openTopicForm(existingTopic: topic);
              },
              child: const Text('Sửa nội dung'),
            ),
          if (topic.canSubmitForApproval)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openProposalSubmissionSheet(topic);
              },
              child: Text(topic.isRejected ? 'Gửi duyệt lại' : 'Gửi xét duyệt'),
            ),
          if (topic.canUpdateProgress)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openProgressDialog(topic);
              },
              child: const Text('Cập nhật tiến độ'),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredTopics;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đề tài cá nhân'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Làm mới',
            onPressed: _loadInitialData,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _buildFilterChip('Tất cả (${_topics.length})', 'all'),
                _buildFilterChip('Bản nháp', 'draft'),
                _buildFilterChip('Chờ duyệt', 'pending'),
                _buildFilterChip('Đã duyệt', 'approved'),
                _buildFilterChip('Bị từ chối', 'rejected'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.folder_open,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Chưa có đề tài nào ở mục này',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => _openTopicForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Tạo đề tài mới'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadInitialData,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 80),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final topic = list[index];
                        final approvalColor = _getApprovalColor(
                          topic.approvalStatus,
                        );
                        final progressColor = _getProgressColor(topic.status);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: 1.5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _showTopicDetail(topic),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          topic.title,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (topic.canEditContent ||
                                          topic.canDelete ||
                                          topic.canUpdateProgress)
                                        SizedBox(
                                          width: 32,
                                          height: 32,
                                          child: PopupMenuButton(
                                            padding: EdgeInsets.zero,
                                            onSelected: (value) {
                                              if (value == 'edit') {
                                                _openTopicForm(
                                                  existingTopic: topic,
                                                );
                                              } else if (value == 'submit') {
                                                _openProposalSubmissionSheet(
                                                  topic,
                                                );
                                              } else if (value == 'progress') {
                                                _openProgressDialog(topic);
                                              } else if (value == 'delete') {
                                                _confirmDelete(topic);
                                              }
                                            },
                                            itemBuilder: (ctx) => [
                                              if (topic.canEditContent)
                                                const PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.edit,
                                                        size: 18,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text(
                                                        'Chỉnh sửa nội dung',
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              if (topic.canSubmitForApproval)
                                                PopupMenuItem(
                                                  value: 'submit',
                                                  child: Row(
                                                    children: [
                                                      const Icon(
                                                        Icons.send,
                                                        size: 18,
                                                        color: Colors.blue,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        topic.isRejected
                                                            ? 'Gửi xét duyệt lại'
                                                            : 'Gửi xét duyệt',
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              if (topic.canUpdateProgress)
                                                const PopupMenuItem(
                                                  value: 'progress',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.trending_up,
                                                        size: 18,
                                                        color: Colors.teal,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text('Cập nhật tiến độ'),
                                                    ],
                                                  ),
                                                ),
                                              if (topic.canDelete)
                                                const PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.delete,
                                                        size: 18,
                                                        color: Colors.red,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text(
                                                        'Xóa',
                                                        style: TextStyle(
                                                          color: Colors.red,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (topic.objective != null &&
                                      topic.objective!.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      topic.objective!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                  if (topic.isRejected &&
                                      topic.activeRejectionReason != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Lý do từ chối: ${topic.activeRejectionReason}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.red.shade800,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: approvalColor.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Text(
                                          topic.approvalStatusLabel,
                                          style: TextStyle(
                                            color: approvalColor,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      if (topic.canUpdateProgress)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: progressColor.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Text(
                                            topic.statusLabel,
                                            style: TextStyle(
                                              color: progressColor,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: topic.source == 'ai'
                                              ? Colors.purple.shade50
                                              : Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Text(
                                          topic.source == 'ai'
                                              ? '✨ Gợi ý AI'
                                              : '✍️ Tự tạo',
                                          style: TextStyle(
                                            color: topic.source == 'ai'
                                                ? Colors.purple.shade700
                                                : Colors.black87,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      if (topic.fieldName != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.teal.shade50,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Text(
                                            topic.fieldName!,
                                            style: TextStyle(
                                              color: Colors.teal.shade800,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (topic.canSubmitForApproval) ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _openProposalSubmissionSheet(topic),
                                        icon: const Icon(Icons.send, size: 16),
                                        label: Text(
                                          topic.isRejected
                                              ? 'Chỉnh sửa & Gửi xét duyệt lại'
                                              : 'Gửi xét duyệt đề tài',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTopicForm(),
        icon: const Icon(Icons.add),
        label: const Text('Thêm đề tài'),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 13)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selected: isSelected,
      onSelected: (selected) {
        if (selected) setState(() => _selectedFilter = value);
      },
    );
  }
}
