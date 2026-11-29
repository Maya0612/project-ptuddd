import 'package:flutter_test/flutter_test.dart';
import 'package:nhom14_app/models/task_model.dart';

void main() {
  final createdAt = DateTime.utc(2026, 11, 22, 10);

  test('round trips task reference URL', () {
    final task = TaskModel(
      id: 'task-1',
      planId: 'plan-1',
      title: 'Hoàn thành đề cương',
      phase: 'Chuẩn bị',
      referenceUrl: 'https://example.com/reference',
      status: TaskStatus.todo,
      orderIndex: 1,
      createdAt: createdAt,
      updatedAt: createdAt,
    );

    final decoded = TaskModel.fromJson(task.toJson());

    expect(decoded.referenceUrl, task.referenceUrl);
  });

  test('reads older task rows without reference URL', () {
    final task = TaskModel.fromJson({
      'id': 'task-1',
      'plan_id': 'plan-1',
      'title': 'Hoàn thành đề cương',
      'phase': 'Chuẩn bị',
      'description': null,
      'due_date': null,
      'status': 'todo',
      'order_index': 1,
      'completed_at': null,
      'created_at': createdAt.toIso8601String(),
      'updated_at': createdAt.toIso8601String(),
    });

    expect(task.referenceUrl, isNull);
  });
}
