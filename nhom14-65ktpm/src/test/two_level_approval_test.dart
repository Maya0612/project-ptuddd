import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhom14_app/models/field_model.dart';
import 'package:nhom14_app/models/personal_topic_model.dart';
import 'package:nhom14_app/models/project_model.dart';
import 'package:nhom14_app/screens/project_approval_screen.dart';
import 'package:nhom14_app/screens/project_form_screen.dart';
import 'package:nhom14_app/services/personal_topic_service.dart';
import 'package:nhom14_app/services/project_repository_service.dart';

class _FakePersonalTopicService extends PersonalTopicService {
  _FakePersonalTopicService({List<TopicReviewItem>? queue})
    : _queue = queue ?? const [];

  final List<TopicReviewItem> _queue;

  String? lastReviewedTopicId;
  bool? lastApprove;
  String? lastRejectionReason;
  String? lastReviewRole;

  @override
  Future<List<TopicReviewItem>> getTopicReviewQueue() async => _queue;

  @override
  Future<void> reviewTopicAsLecturer({
    required String topicId,
    required bool approve,
    String? rejectionReason,
  }) async {
    lastReviewRole = 'lecturer';
    lastReviewedTopicId = topicId;
    lastApprove = approve;
    lastRejectionReason = rejectionReason;
  }

  @override
  Future<void> reviewTopicAsAdmin({
    required String topicId,
    required bool approve,
    String? rejectionReason,
  }) async {
    lastReviewRole = 'admin';
    lastReviewedTopicId = topicId;
    lastApprove = approve;
    lastRejectionReason = rejectionReason;
  }
}

class _FakeProjectRepositoryService extends ProjectRepositoryService {
  _FakeProjectRepositoryService({
    List<FieldModel>? fields,
    List<ProjectModel>? projects,
    List<LecturerOption>? lecturers,
  }) : _fields = fields ?? const [FieldModel(id: 'f1', name: 'AI')],
       _projects = projects ?? const [],
       _lecturers =
           lecturers ??
           const [
             LecturerOption(id: 'lec-1', fullName: 'TS. Nguyễn Văn A'),
             LecturerOption(id: 'lec-2', fullName: 'TS. Trần Thị B'),
           ];

  final List<FieldModel> _fields;
  final List<ProjectModel> _projects;
  final List<LecturerOption> _lecturers;

  String? lastSubmittedProjectId;
  String? lastSubmittedSupervisorId;
  String? lastReviewedProjectId;
  bool? lastReviewApprove;
  String? lastReviewReason;
  int? lastReviewLevel;

  @override
  Future<List<FieldModel>> fetchFields() async => _fields;

  @override
  Future<List<ProjectModel>> fetchProjectsForManager() async => _projects;

  @override
  Future<List<ProjectModel>> fetchProjectsForStudent() async => _projects;

  @override
  Future<List<LecturerOption>> getLecturers() async => _lecturers;

  @override
  Future<String> submitOrResubmitProposal({
    String? projectId,
    required String title,
    required String supervisorId,
    String? fieldId,
    int? year,
    String? description,
    String? approach,
    List<String> technologies = const [],
  }) async {
    lastSubmittedProjectId = projectId;
    lastSubmittedSupervisorId = supervisorId;
    return projectId ?? 'new-project-id';
  }

  @override
  Future<void> reviewProposalLevel1({
    required String projectId,
    required bool approve,
    String? reason,
  }) async {
    lastReviewLevel = 1;
    lastReviewedProjectId = projectId;
    lastReviewApprove = approve;
    lastReviewReason = reason;
  }

  @override
  Future<void> reviewProposalLevel2({
    required String projectId,
    required bool approve,
    String? reason,
  }) async {
    lastReviewLevel = 2;
    lastReviewedProjectId = projectId;
    lastReviewApprove = approve;
    lastReviewReason = reason;
  }
}

void main() {
  test(
    'ProjectModel maps supervisor_id, rejection_reason and 5 new statuses',
    () {
      final model = ProjectModel.fromJson({
        'id': 'p1',
        'title': 'Đề tài AI',
        'supervisor_id': 'lec-1',
        'supervisor_name': 'TS. Nguyễn Văn A',
        'rejection_reason': 'Cần làm rõ phạm vi',
        'status': 'rejected_lecturer',
      });

      expect(model.supervisorId, 'lec-1');
      expect(model.rejectionReason, 'Cần làm rõ phạm vi');
      expect(model.isRejectedLecturer, isTrue);
      expect(model.isRejectedProposal, isTrue);
      expect(model.statusLabel, 'GV từ chối');

      expect(
        model.copyWith(status: 'pending_lecturer').isPendingLecturer,
        isTrue,
      );
      expect(model.copyWith(status: 'pending_admin').isPendingAdmin, isTrue);
      expect(model.copyWith(status: 'approved').isApproved, isTrue);
      expect(model.copyWith(status: 'rejected_admin').isRejectedAdmin, isTrue);
    },
  );

  testWidgets(
    'ProjectFormScreen loads lecturers and resubmits rejected proposal',
    (tester) async {
      final service = _FakeProjectRepositoryService();
      const rejectedProposal = ProjectModel(
        id: 'prop-1',
        title: 'Đề tài cũ',
        supervisorId: 'lec-1',
        supervisorName: 'TS. Nguyễn Văn A',
        status: 'rejected_lecturer',
        rejectionReason: 'Thiếu kiến trúc hệ thống',
        year: 2026,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProjectFormScreen(
            userRole: 'student',
            fields: const [FieldModel(id: 'f1', name: 'AI')],
            initialProject: rejectedProposal,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Thiếu kiến trúc hệ thống'), findsOneWidget);
      expect(find.text('Gửi lại đề xuất'), findsOneWidget);

      await tester.ensureVisible(find.text('Gửi lại đề xuất'));
      await tester.tap(find.text('Gửi lại đề xuất'));
      await tester.pumpAndSettle();

      expect(service.lastSubmittedProjectId, 'prop-1');
      expect(service.lastSubmittedSupervisorId, 'lec-1');
    },
  );

  testWidgets(
    'ProjectApprovalScreen admin table displays proposals and requires rejection reason',
    (tester) async {
      final service = _FakeProjectRepositoryService(
        projects: const [
          ProjectModel(
            id: 'p-admin',
            title: 'Đề tài chờ Admin',
            studentCode: '2051060001',
            studentName: 'Nguyễn Văn An',
            className: '65KTPM1',
            supervisorId: 'lec-1',
            supervisorName: 'TS. Nguyễn Văn A',
            departmentName: 'CNPM',
            status: 'pending_admin',
          ),
          ProjectModel(
            id: 'p-pub',
            title: 'Đồ án kho đã công bố',
            status: 'published',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProjectApprovalScreen(userRole: 'admin', service: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đề tài chờ Admin'), findsOneWidget);
      expect(find.text('Đồ án kho đã công bố'), findsNothing);
      expect(find.text('Chờ Admin duyệt'), findsOneWidget);
      expect(find.text('Lý do từ chối'), findsOneWidget);
      expect(find.text('Đồng ý'), findsOneWidget);
      expect(find.text('Từ chối'), findsOneWidget);

      await tester.ensureVisible(find.text('Từ chối'));
      await tester.tap(find.text('Từ chối'));
      await tester.pumpAndSettle();

      expect(find.text('Từ chối đề xuất đề tài'), findsOneWidget);

      await tester.tap(find.text('Xác nhận từ chối'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập lý do từ chối'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).last,
        'Nội dung chưa đạt yêu cầu',
      );
      await tester.tap(find.text('Xác nhận từ chối'));
      await tester.pumpAndSettle();

      expect(service.lastReviewLevel, 2);
      expect(service.lastReviewedProjectId, 'p-admin');
      expect(service.lastReviewApprove, isFalse);
      expect(service.lastReviewReason, 'Nội dung chưa đạt yêu cầu');
    },
  );

  testWidgets(
    'ProjectApprovalScreen reviews personal_topics via PersonalTopicService',
    (tester) async {
      final topicService = _FakePersonalTopicService(
        queue: const [
          TopicReviewItem(
            id: 'topic-lec',
            userId: 'u1',
            fullName: 'Lê Văn C',
            studentCode: '2051060002',
            className: '65KTPM2',
            title: 'Đề tài duyệt cấp 1',
            approvalStatus: 'pending_lecturer',
            lecturerName: 'TS. Nguyễn Văn A',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProjectApprovalScreen(
            userRole: 'lecturer',
            topicService: topicService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đề tài duyệt cấp 1'), findsOneWidget);
      expect(find.text('Chờ GV duyệt'), findsOneWidget);
      expect(find.text('Đồng ý'), findsOneWidget);

      await tester.ensureVisible(find.text('Đồng ý'));
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận duyệt (Cấp 1)'), findsOneWidget);
      await tester.tap(find.text('Đồng ý').last);
      await tester.pumpAndSettle();

      expect(topicService.lastReviewRole, 'lecturer');
      expect(topicService.lastReviewedTopicId, 'topic-lec');
      expect(topicService.lastApprove, isTrue);
    },
  );
}
