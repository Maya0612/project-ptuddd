import 'package:flutter_test/flutter_test.dart';
import 'package:nhom14_app/models/personal_topic_model.dart';

void main() {
  test('defaults missing approval status to draft', () {
    const topic = PersonalTopic(title: 'Nghiên cứu xe tự lái');

    expect(topic.approvalStatus, 'draft');
  });

  test('maps personal topic rows to the shared Supabase schema', () {
    final topic = PersonalTopic.fromJson({
      'id': 'topic-1',
      'user_id': 'student-1',
      'field_id': 'field-1',
      'fields': {'name': 'Trí tuệ nhân tạo'},
      'title': 'Nghiên cứu xe tự lái',
      'objective': 'Xây dựng mô hình nhận diện',
      'approach': 'Huấn luyện và đánh giá mô hình',
      'technologies': ['Flutter', 'Supabase'],
      'status': 'preparing',
      'approval_status': 'approved',
      'source': 'ai',
      'created_at': '2026-11-28T10:00:00Z',
      'updated_at': '2026-11-28T10:00:00Z',
    });

    expect(topic.fieldName, 'Trí tuệ nhân tạo');
    expect(topic.objective, 'Xây dựng mô hình nhận diện');
    expect(topic.approach, 'Huấn luyện và đánh giá mô hình');
    expect(topic.technologies, ['Flutter', 'Supabase']);
    expect(topic.statusLabel, 'Đang chuẩn bị');
    expect(topic.approvalStatus, 'approved');
    expect(topic.source, 'ai');
  });

  test('serializes only writable columns for insert and update', () {
    const topic = PersonalTopic(
      id: 'existing-topic-id',
      userId: 'student-1',
      fieldId: 'field-1',
      title: 'Nghiên cứu xe tự lái',
      objective: 'Xây dựng mô hình nhận diện',
      approach: 'Huấn luyện và đánh giá mô hình',
      technologies: ['Flutter', 'Supabase'],
      status: 'preparing',
      approvalStatus: 'approved',
      lecturerId: 'lecturer-1',
    );

    // Không cho phép thay đổi user_id của đề tài đã tồn tại trong payload update
    expect(topic.toUpdateJson().containsKey('user_id'), isFalse);
    expect(topic.toUpdateJson().containsKey('id'), isFalse);

    // Không cho phép client tự cập nhật trạng thái xét duyệt hoặc thông tin người xét duyệt
    expect(topic.toUpdateJson().containsKey('approval_status'), isFalse);
    expect(topic.toUpdateJson().containsKey('lecturer_id'), isFalse);
    expect(topic.toUpdateJson().containsKey('submitted_at'), isFalse);
    expect(topic.toUpdateJson().containsKey('admin_reviewed_by'), isFalse);
    expect(topic.toUpdateJson().containsKey('status'), isFalse);

    // Kiểm tra chính xác các cột được phép ghi theo migration 03, 07, 08, 10
    const newTopic = PersonalTopic(
      fieldId: 'field-1',
      title: 'Nghiên cứu xe tự lái',
      objective: 'Xây dựng mô hình nhận diện',
      approach: 'Huấn luyện và đánh giá mô hình',
      technologies: ['Flutter', 'Supabase'],
    );

    expect(newTopic.toInsertJson().keys.toSet(), {
      'field_id',
      'title',
      'objective',
      'approach',
      'technologies',
      'source',
    });
    expect(newTopic.toUpdateJson().keys.toSet(), {
      'field_id',
      'title',
      'objective',
      'approach',
      'technologies',
    });
    expect(newTopic.toInsertJson().containsKey('status'), isFalse);
    expect(newTopic.toInsertJson()['technologies'], ['Flutter', 'Supabase']);
  });
}
