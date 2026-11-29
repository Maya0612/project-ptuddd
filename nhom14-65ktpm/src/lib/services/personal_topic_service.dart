import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/personal_topic_model.dart';

class PersonalTopicService {
  final SupabaseClient _supabase;

  // Hỗ trợ truyền tham số {SupabaseClient? client} cho module Planning & Test của nhóm
  PersonalTopicService({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  String get _currentUserId {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Người dùng chưa đăng nhập hệ thống');
    }
    return user.id;
  }

  Future<StudentProfileInfo?> fetchCurrentStudentProfile() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', _currentUserId)
          .maybeSingle();
      if (response == null) return null;
      return StudentProfileInfo.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  Future<List<FieldItem>> fetchFields() async {
    try {
      final response = await _supabase.from('fields').select();
      return (response as List)
          .map((json) => FieldItem.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<LecturerItem>> fetchAvailableLecturers() async {
    final response = await _supabase.rpc('get_available_lecturers');
    return (response as List)
        .map((json) => LecturerItem.fromJson(json))
        .toList();
  }

  // M4-03: Xem danh sách đề tài cá nhân
  Future<List<PersonalTopic>> fetchPersonalTopics() async {
    final response = await _supabase
        .from('personal_topics')
        .select('*, fields(*)')
        .eq('user_id', _currentUserId)
        .isFilter('archived_at', null)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => PersonalTopic.fromJson(json))
        .toList();
  }

  // Giữ hàm này cho module Planning (TV5) lấy danh sách đề tài đã duyệt
  Future<List<PersonalTopic>> fetchApprovedPersonalTopics() async {
    final response = await _supabase
        .from('personal_topics')
        .select('*, fields(*)')
        .eq('user_id', _currentUserId)
        .eq('approval_status', 'approved')
        .isFilter('archived_at', null)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => PersonalTopic.fromJson(json))
        .toList();
  }

  // M4-01: Tạo đề tài cá nhân thủ công
  Future<PersonalTopic> createTopic(PersonalTopic topic) async {
    final data = topic.toInsertJson();
    data['user_id'] = _currentUserId;
    data['source'] = 'manual';

    final response = await _supabase
        .from('personal_topics')
        .insert(data)
        .select('*, fields(*)')
        .single();

    return PersonalTopic.fromJson(response);
  }

  // M4-02: Tiếp nhận đề tài từ gợi ý AI
  Future<PersonalTopic> saveFromAiSuggestion({
    required String title,
    String? fieldId,
    String? objective,
    String? approach,
    List<String> technologies = const [],
  }) async {
    final data = {
      'user_id': _currentUserId,
      'field_id': fieldId,
      'title': title,
      'objective': objective,
      'approach': approach,
      'technologies': technologies,
      'source': 'ai',
    };

    final response = await _supabase
        .from('personal_topics')
        .insert(data)
        .select('*, fields(*)')
        .single();

    return PersonalTopic.fromJson(response);
  }

  // M4-05: Chỉnh sửa nội dung đề tài
  Future<void> updateTopicContent(PersonalTopic topic) async {
    if (topic.id == null) return;
    await _supabase
        .from('personal_topics')
        .update(topic.toContentUpdateJson())
        .eq('id', topic.id!)
        .eq('user_id', _currentUserId);
  }

  // M4-11: Cập nhật trạng thái thực hiện (khi đã duyệt)
  Future<void> updateTopicProgress(String topicId, String newStatus) async {
    await _supabase
        .from('personal_topics')
        .update({'status': newStatus})
        .eq('id', topicId)
        .eq('user_id', _currentUserId);
  }

  // M4-07 & M4-10: Gửi đề xuất xét duyệt 2 cấp
  Future<void> submitTopicForApproval({
    required String topicId,
    required String lecturerId,
  }) async {
    await _supabase.rpc(
      'submit_personal_topic',
      params: {
        'p_topic_id': topicId,
        'p_lecturer_id': lecturerId,
      },
    );
  }

  // M4-06: Xóa đề tài
  Future<void> deleteTopic(String topicId) async {
    await _supabase
        .from('personal_topics')
        .delete()
        .eq('id', topicId)
        .eq('user_id', _currentUserId);
  }
}
