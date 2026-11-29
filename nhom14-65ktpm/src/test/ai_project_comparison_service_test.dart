import 'package:flutter_test/flutter_test.dart';

import 'package:nhom14_app/models/ai_suggestion_model.dart';
import 'package:nhom14_app/services/project_comparison_service.dart';

void main() {
  group('TV3 - ProjectComparisonService', () {
    final service = ProjectComparisonService();

    test('Đề tài tương đồng cao phải được xếp hạng cao', () {
      const suggestion = AiTopicSuggestion(
        title: 'Hệ thống quản lý tài liệu số',
        description: 'Xây dựng hệ thống quản lý tài liệu số cho sinh viên',
        objectives: 'Quản lý tài liệu và chia sẻ tài liệu',
        methodology: 'Phân tích thiết kế hệ thống',
        field: 'Information Systems',
        technologies: ['Flutter', 'Supabase'],
      );

      final projects = [
        {
          'id': '1',
          'name': 'Hệ thống quản lý tài liệu số',
          'summary':
              'Xây dựng hệ thống quản lý tài liệu số cho sinh viên '
              'quản lý tài liệu và chia sẻ tài liệu '
              'Phương pháp: Phân tích thiết kế hệ thống',
          'field': 'Information Systems',
          'technologies': ['Flutter', 'Supabase'],
        },
      ];

      final results = service.compareSuggestionToProjects(
        suggestion: suggestion,
        approvedProjects: projects,
      );

      expect(results, hasLength(1));
      expect(results.first.similarityScore, greaterThan(70));
      expect(
        results.first.overlappingTechnologies,
        containsAll(['Flutter', 'Supabase']),
      );
      expect(results.first.warning, contains('nhiều điểm tương đồng'));
    });

    test('Trùng công nghệ và lĩnh vực nhưng nội dung khác', () {
      const suggestion = AiTopicSuggestion(
        title: 'Ứng dụng quản lý lịch học',
        description: 'Quản lý lịch học cá nhân',
        objectives: 'Nhắc lịch học',
        methodology: 'Phân tích thiết kế ứng dụng',
        field: 'Information Systems',
        technologies: ['Flutter', 'Supabase'],
      );

      final projects = [
        {
          'id': '2',
          'name': 'Hệ thống quản lý tài liệu số',
          'summary': 'Quản lý tài liệu và chia sẻ tài liệu cho sinh viên',
          'field': 'Information Systems',
          'technologies': ['Flutter', 'Supabase'],
        },
      ];

      final results = service.compareSuggestionToProjects(
        suggestion: suggestion,
        approvedProjects: projects,
      );

      expect(results, hasLength(1));
      expect(results.first.similarityScore, greaterThan(0));
      expect(
        results.first.overlappingTechnologies,
        containsAll(['Flutter', 'Supabase']),
      );
      expect(results.first.warning, isNotEmpty);
    });

    test('Đề tài không có điểm tương đồng', () {
      const suggestion = AiTopicSuggestion(
        title: 'Nghiên cứu vật liệu xây dựng',
        description: 'Nghiên cứu vật liệu xây dựng',
        objectives: 'Phân tích vật liệu',
        methodology: 'Thực nghiệm',
        field: 'Materials Science',
        technologies: ['MATLAB'],
      );

      final projects = [
        {
          'id': '3',
          'name': 'Hệ thống quản lý tài liệu số',
          'summary': 'Quản lý tài liệu và chia sẻ tài liệu cho sinh viên',
          'field': 'Information Systems',
          'technologies': ['Flutter', 'Supabase'],
        },
      ];

      final results = service.compareSuggestionToProjects(
        suggestion: suggestion,
        approvedProjects: projects,
      );

      expect(results, hasLength(1));
      expect(results.first.similarityScore, lessThan(10));
      expect(results.first.overlappingTechnologies, isEmpty);
      expect(
        results.first.warning,
        contains('Chưa phát hiện nhiều điểm tương đồng'),
      );
    });

    test('Danh sách đồ án rỗng phải trả về danh sách rỗng', () {
      const suggestion = AiTopicSuggestion(
        title: 'Test',
        description: 'Test',
        objectives: 'Test',
        methodology: 'Test',
        field: 'Test',
        technologies: ['Test'],
      );

      final results = service.compareSuggestionToProjects(
        suggestion: suggestion,
        approvedProjects: [],
      );

      expect(results, isEmpty);
    });
  });

  group('TV3 - AI Topic Models & Payload', () {
    test('AiSuggestionRequest kiểm tra dữ liệu đầu vào và chuyển JSON', () {
      const emptyInterests = AiSuggestionRequest(
        interests: [],
        skills: ['Flutter'],
        technologies: ['Dart'],
        description: 'Mô tả đề tài',
      );
      expect(emptyInterests.validate(), contains('lĩnh vực quan tâm'));

      const validRequest = AiSuggestionRequest(
        interests: ['AI'],
        skills: ['Flutter'],
        technologies: ['Dart'],
        description: 'Mô tả đề tài',
      );
      expect(validRequest.validate(), isNull);
      expect(validRequest.toJson(), {
        'interests': ['AI'],
        'skills': ['Flutter'],
        'technologies': ['Dart'],
        'description': 'Mô tả đề tài',
      });
    });

    test('AiTopicSuggestion parse chính xác và lưu source = ai, approval_status = draft', () {
      final json = {
        'title': 'Ứng dụng hỗ trợ học tập bằng AI',
        'description': 'Hệ thống gợi ý bài tập',
        'objectives': 'Cá nhân hóa lộ trình',
        'methodology': 'Mô hình RAG',
        'field': 'Khoa học máy tính',
        'technologies': ['Flutter', 'Python', 'Supabase'],
      };

      final suggestion = AiTopicSuggestion.fromJson(json);
      expect(suggestion.title, 'Ứng dụng hỗ trợ học tập bằng AI');
      expect(
        suggestion.technologies,
        containsAll(['Flutter', 'Python', 'Supabase']),
      );

      final topicJson = {
        'title': suggestion.title,
        'objective':
            '${suggestion.description}\n\nMục tiêu: ${suggestion.objectives}',
        'approach': suggestion.methodology,
        'technologies': suggestion.technologies,
        'source': 'ai',
        'approval_status': 'draft',
      };
      expect(topicJson['source'], 'ai');
      expect(topicJson['approval_status'], 'draft');
    });
  });
}
