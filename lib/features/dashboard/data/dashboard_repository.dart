import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/dashboard_summary.dart';

class DashboardRepository {
  const DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardSummary?> loadSummary() async {
    if (_client.auth.currentUser == null) return null;
    final result = await _client.rpc('get_dashboard_summary');
    return DashboardSummary.fromJson(result);
  }
}
