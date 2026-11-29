import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';

/// Nguồn dữ liệu đồ án đã duyệt/công bố dành riêng cho chức năng AI TV3.
///
/// Chỉ truy vấn các trường nội dung cần cho việc đối chiếu,
/// không lấy thông tin định danh cá nhân của sinh viên.
class AiProjectComparisonDataService {
  AiProjectComparisonDataService({SupabaseClient? client})
    : _client = client ?? SupabaseConfig.client;

  final SupabaseClient _client;

  /// Lấy đồ án đã được duyệt hoặc đã công bố từ view dành cho AI.
  ///
  /// Chuyển cấu trúc dữ liệu Supabase thành Map mà
  /// ProjectComparisonService đang sử dụng.
  Future<List<Map<String, dynamic>>> fetchApprovedProjects() async {
    final response = await _client
        .from('ai_published_projects')
        .select('id, title, description, approach, technologies, field_name')
        .order('title', ascending: true);

    return (response as List).map((item) {
      final row = Map<String, dynamic>.from(item as Map);

      final description = row['description']?.toString().trim() ?? '';
      final approach = row['approach']?.toString().trim() ?? '';

      final technologies = row['technologies'];
      final technologyList = technologies is List
          ? technologies
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty)
                .toList()
          : <String>[];

      return <String, dynamic>{
        'id': row['id']?.toString() ?? '',
        'name': row['title']?.toString() ?? '',
        'summary': [
          description,
          if (approach.isNotEmpty) 'Phương pháp: $approach',
        ].where((value) => value.isNotEmpty).join('\n\n'),
        'field': row['field_name']?.toString() ?? '',
        'technologies': technologyList,
      };
    }).where((project) {
      return (project['name'] as String).trim().isNotEmpty;
    }).toList();
  }
}