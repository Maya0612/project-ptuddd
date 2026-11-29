import 'package:flutter_test/flutter_test.dart';

import '../lib/models/ai_suggestion_model.dart';
import '../lib/services/project_comparison_service.dart';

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
      expect(results.first.overlappingTechnologies,
          containsAll(['Flutter', 'Supabase']));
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
      expect(results.first.overlappingTechnologies,
          containsAll(['Flutter', 'Supabase']));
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
      expect(results.first.warning,
          contains('Chưa phát hiện nhiều điểm tương đồng'));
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
}

