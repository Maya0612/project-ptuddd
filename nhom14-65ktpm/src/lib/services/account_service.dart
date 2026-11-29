import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';

class AccountService {
  static Future<Map<String, dynamic>> call(
    String function,
    Map<String, dynamic> body,
  ) async {
    try {
      final r = await supabase.functions.invoke(function, body: body);
      final data = r.data;
      if (data is Map && data['success'] == true) {
        return Map<String, dynamic>.from(data);
      }
      throw Exception(
        data is Map ? data['error'] ?? 'Yêu cầu thất bại' : 'Yêu cầu thất bại',
      );
    } on FunctionException catch (e) {
      final d = e.details;
      throw Exception(
        d is Map
            ? d['error'] ?? 'Yêu cầu thất bại'
            : 'Yêu cầu thất bại (${e.status})',
      );
    }
  }
}
