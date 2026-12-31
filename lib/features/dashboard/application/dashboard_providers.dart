import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/authentication/application/auth_providers.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : DashboardRepository(client);
});

final dashboardSummaryProvider = FutureProvider<DashboardSummary?>((ref) {
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository?.loadSummary();
});
