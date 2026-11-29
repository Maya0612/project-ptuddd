class FieldItem {
  final String id;
  final String name;

  const FieldItem({required this.id, required this.name});

  factory FieldItem.fromJson(Map<String, dynamic> json) {
    return FieldItem(
      id: json['id'].toString(),
      name: json['name'] ?? json['title'] ?? 'Chưa đặt tên',
    );
  }
}

class LecturerItem {
  final String id;
  final String fullName;

  const LecturerItem({required this.id, required this.fullName});

  factory LecturerItem.fromJson(Map<String, dynamic> json) {
    return LecturerItem(
      id: json['id'].toString(),
      fullName: json['full_name'] ?? 'Giảng viên chưa cập nhật tên',
    );
  }
}

class StudentProfileInfo {
  final String id;
  final String fullName;
  final String email;
  final String? studentCode;
  final String? className;
  final String? department;

  const StudentProfileInfo({
    required this.id,
    required this.fullName,
    required this.email,
    this.studentCode,
    this.className,
    this.department,
  });

  factory StudentProfileInfo.fromJson(Map<String, dynamic> json) {
    return StudentProfileInfo(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      studentCode: json['student_code'] ?? json['mssv'] ?? json['code'],
      className: json['class_name'] ?? json['lop'],
      department: json['department'] ?? json['bo_mon'],
    );
  }
}

class PersonalTopic {
  final String? id;
  final String userId;
  final String? fieldId;
  final String? fieldName;
  final String title;
  final String? objective;
  final String? approach;
  final List<String> technologies;
  final String status; // 'exploring', 'preparing', 'in_progress', 'completed'
  final String source; // 'manual', 'ai'
  final String approvalStatus; // 'draft', 'pending_lecturer', 'rejected_lecturer', 'pending_admin', 'rejected_admin', 'approved'
  final String? lecturerId;
  final DateTime? submittedAt;
  final DateTime? lecturerReviewedAt;
  final String? lecturerRejectionReason;
  final DateTime? adminReviewedAt;
  final String? adminRejectionReason;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Giữ const constructor và userId tùy chọn để tương thích với các file test của nhóm
  const PersonalTopic({
    this.id,
    this.userId = '',
    this.fieldId,
    this.fieldName,
    required this.title,
    this.objective,
    this.approach,
    this.technologies = const [],
    this.status = 'exploring',
    this.source = 'manual',
    this.approvalStatus = 'draft',
    this.lecturerId,
    this.submittedAt,
    this.lecturerReviewedAt,
    this.lecturerRejectionReason,
    this.adminReviewedAt,
    this.adminRejectionReason,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory PersonalTopic.fromJson(Map<String, dynamic> json) {
    String? extractedFieldName;
    if (json['fields'] != null && json['fields'] is Map) {
      extractedFieldName = json['fields']['name'] ?? json['fields']['title'];
    }

    List<String> techList = [];
    if (json['technologies'] != null && json['technologies'] is List) {
      techList = (json['technologies'] as List)
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    return PersonalTopic(
      id: json['id']?.toString(),
      userId: json['user_id']?.toString() ?? '',
      fieldId: json['field_id']?.toString(),
      fieldName: extractedFieldName,
      title: json['title'] ?? '',
      objective: json['objective'],
      approach: json['approach'],
      technologies: techList,
      status: json['status'] ?? 'exploring',
      source: json['source'] ?? 'manual',
      approvalStatus: json['approval_status'] ?? 'draft',
      lecturerId: json['lecturer_id']?.toString(),
      submittedAt: json['submitted_at'] != null
          ? DateTime.parse(json['submitted_at'])
          : null,
      lecturerReviewedAt: json['lecturer_reviewed_at'] != null
          ? DateTime.parse(json['lecturer_reviewed_at'])
          : null,
      lecturerRejectionReason: json['lecturer_rejection_reason'],
      adminReviewedAt: json['admin_reviewed_at'] != null
          ? DateTime.parse(json['admin_reviewed_at'])
          : null,
      adminRejectionReason: json['admin_rejection_reason'],
      archivedAt: json['archived_at'] != null
          ? DateTime.parse(json['archived_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toInsertJson() {
    final map = <String, dynamic>{
      'field_id': fieldId,
      'title': title,
      'objective': objective,
      'approach': approach,
      'technologies': technologies,
      'source': source,
    };
    if (userId.isNotEmpty) {
      map['user_id'] = userId;
    }
    return map;
  }

  Map<String, dynamic> toContentUpdateJson() {
    return {
      'field_id': fieldId,
      'title': title,
      'objective': objective,
      'approach': approach,
      'technologies': technologies,
    };
  }

  // Giữ hàm toUpdateJson() tương thích với schema chỉ cho phép cập nhật nội dung
  Map<String, dynamic> toUpdateJson() {
    return {
      'field_id': fieldId,
      'title': title,
      'objective': objective,
      'approach': approach,
      'technologies': technologies,
    };
  }

  bool get canEditContent =>
      approvalStatus == 'draft' ||
      approvalStatus == 'rejected_lecturer' ||
      approvalStatus == 'rejected_admin';

  bool get canDelete => canEditContent;

  bool get canSubmitForApproval => canEditContent;

  bool get canUpdateProgress => approvalStatus == 'approved';

  bool get isRejected =>
      approvalStatus == 'rejected_lecturer' ||
      approvalStatus == 'rejected_admin';

  String? get activeRejectionReason {
    if (approvalStatus == 'rejected_lecturer') return lecturerRejectionReason;
    if (approvalStatus == 'rejected_admin') return adminRejectionReason;
    return null;
  }

  String get approvalStatusLabel {
    switch (approvalStatus) {
      case 'pending_lecturer':
        return 'Chờ GV duyệt';
      case 'rejected_lecturer':
        return 'GV từ chối';
      case 'pending_admin':
        return 'GV đã duyệt (Chờ Admin)';
      case 'rejected_admin':
        return 'Admin từ chối';
      case 'approved':
        return 'Đã duyệt';
      case 'draft':
      default:
        return 'Bản nháp';
    }
  }

  String get statusLabel {
    switch (status) {
      case 'preparing':
        return 'Đang chuẩn bị';
      case 'in_progress':
        return 'Đang thực hiện';
      case 'completed':
        return 'Hoàn thành';
      case 'exploring':
      default:
        return 'Đang tìm hiểu';
    }
  }
}

class TopicReviewItem {
  final String id;
  final String userId;
  final String fullName;
  final String? studentCode;
  final String? className;
  final String title;
  final String? fieldId;
  final String? fieldName;
  final String? objective;
  final String? approach;
  final List<String> technologies;
  final String source;
  final String approvalStatus;
  final DateTime? submittedAt;
  final String? lecturerId;
  final String? lecturerName;
  final DateTime? lecturerReviewedAt;

  const TopicReviewItem({
    required this.id,
    required this.userId,
    required this.fullName,
    this.studentCode,
    this.className,
    required this.title,
    this.fieldId,
    this.fieldName,
    this.objective,
    this.approach,
    this.technologies = const [],
    this.source = 'manual',
    required this.approvalStatus,
    this.submittedAt,
    this.lecturerId,
    this.lecturerName,
    this.lecturerReviewedAt,
  });

  factory TopicReviewItem.fromJson(Map<String, dynamic> json) {
    List<String> techList = [];
    if (json['technologies'] != null && json['technologies'] is List) {
      techList = (json['technologies'] as List)
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    String? extractedFieldName;
    if (json['fields'] != null && json['fields'] is Map) {
      extractedFieldName = json['fields']['name'] ?? json['fields']['title'];
    }

    return TopicReviewItem(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Chưa cập nhật tên',
      studentCode: json['student_code']?.toString(),
      className: json['class_name']?.toString(),
      title: json['title']?.toString() ?? '',
      fieldId: json['field_id']?.toString(),
      fieldName: extractedFieldName,
      objective: json['objective']?.toString(),
      approach: json['approach']?.toString(),
      technologies: techList,
      source: json['source']?.toString() ?? 'manual',
      approvalStatus: json['approval_status']?.toString() ?? '',
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'].toString())
          : null,
      lecturerId: json['lecturer_id']?.toString(),
      lecturerName: json['lecturer_name']?.toString(),
      lecturerReviewedAt: json['lecturer_reviewed_at'] != null
          ? DateTime.tryParse(json['lecturer_reviewed_at'].toString())
          : null,
    );
  }

  bool get isPendingLecturer => approvalStatus == 'pending_lecturer';
  bool get isPendingAdmin => approvalStatus == 'pending_admin';

  String get approvalStatusLabel {
    switch (approvalStatus) {
      case 'pending_lecturer':
        return 'Chờ GV duyệt';
      case 'pending_admin':
        return 'Chờ Admin duyệt';
      case 'approved':
        return 'Đã duyệt';
      case 'rejected_lecturer':
        return 'GV từ chối';
      case 'rejected_admin':
        return 'Admin từ chối';
      default:
        return approvalStatus;
    }
  }
}
