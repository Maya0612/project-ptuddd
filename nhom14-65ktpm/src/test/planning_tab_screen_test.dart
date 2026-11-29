import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhom14_app/models/personal_topic_model.dart';
import 'package:nhom14_app/models/plan_model.dart';
import 'package:nhom14_app/models/task_model.dart';
import 'package:nhom14_app/screens/planning_tab_screen.dart';
import 'package:nhom14_app/services/personal_topic_service.dart';
import 'package:nhom14_app/services/planning_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakePersonalTopicService extends PersonalTopicService {
  _FakePersonalTopicService(List<PersonalTopic> topics)
    : this._(
        SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
        topics,
      );

  _FakePersonalTopicService._(this.client, this.topics)
    : super(client: client) {
    client.auth.stopAutoRefresh();
  }

  final SupabaseClient client;
  final List<PersonalTopic> topics;

  void dispose() {
    client.auth.stopAutoRefresh();
    client.dispose();
  }

  @override
  Future<List<PersonalTopic>> fetchApprovedPersonalTopics() async => topics;
}

class _FakePlanningService extends PlanningService {
  _FakePlanningService()
    : this._(
        SupabaseClient(
          'https://example.supabase.co',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  _FakePlanningService._(this.client) : super(client: client) {
    client.auth.stopAutoRefresh();
  }

  final SupabaseClient client;
  PlanModel? plan;
  final tasks = <TaskModel>[];

  void dispose() {
    client.auth.stopAutoRefresh();
    client.dispose();
  }

  @override
  Future<List<PlanModel>> getPlans({required String personalTopicId}) async =>
      plan == null ? [] : [plan!];

  @override
  Future<PlanModel> createPlan(PlanModel plan) async {
    this.plan = PlanModel(
      id: 'plan-1',
      personalTopicId: plan.personalTopicId,
      title: plan.title,
      description: plan.description,
      startDate: plan.startDate,
      endDate: plan.endDate,
      status: plan.status,
      createdAt: plan.createdAt,
      updatedAt: plan.updatedAt,
    );
    return this.plan!;
  }

  @override
  Future<List<TaskModel>> getTasks({required String planId}) async =>
      List.of(tasks);

  @override
  Future<TaskModel> createTask(TaskModel task) async {
    final saved = TaskModel(
      id: 'task-${tasks.length + 1}',
      planId: task.planId,
      title: task.title,
      phase: task.phase,
      description: task.description,
      dueDate: task.dueDate,
      referenceUrl: task.referenceUrl,
      status: task.status,
      orderIndex: task.orderIndex,
      completedAt: task.completedAt,
      createdAt: task.createdAt,
      updatedAt: task.updatedAt,
    );
    tasks.add(saved);
    return saved;
  }
}

void main() {
  testWidgets('blocks plan creation when there is no approved topic', (
    tester,
  ) async {
    final topicService = _FakePersonalTopicService([]);
    addTearDown(topicService.dispose);

    await tester.pumpWidget(
      MaterialApp(home: PlanningTabScreen(topicService: topicService)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Bạn cần có đề tài đã được duyệt trước khi lập kế hoạch.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('creates a plan and task from an approved topic', (tester) async {
    final topicService = _FakePersonalTopicService([
      const PersonalTopic(
        id: 'topic-1',
        title: 'Đề tài đã duyệt',
        approvalStatus: 'approved',
      ),
    ]);
    final planningService = _FakePlanningService();
    addTearDown(topicService.dispose);
    addTearDown(planningService.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningTabScreen(
          topicService: topicService,
          planningService: planningService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Kế hoạch nhóm');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(planningService.plan?.personalTopicId, 'topic-1');
    expect(find.text('Kế hoạch nhóm'), findsOneWidget);

    await tester.tap(find.text('Kế hoạch nhóm'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Thêm công việc'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Phân tích yêu cầu',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Chuẩn bị');
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'https://example.com/reference',
    );
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(planningService.tasks.single.title, 'Phân tích yêu cầu');
    expect(
      planningService.tasks.single.referenceUrl,
      'https://example.com/reference',
    );
    expect(
      find.widgetWithText(TextButton, 'Tài liệu tham khảo'),
      findsOneWidget,
    );
  });
}
