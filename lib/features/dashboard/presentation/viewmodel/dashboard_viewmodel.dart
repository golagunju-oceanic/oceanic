import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/dashboard/data/models/dashboard_response.dart';
import 'package:oceanic/features/dashboard/presentation/providers/dashboard_provider.dart';

class DashboardViewModel extends AsyncNotifier<DashboardResponse> {
  @override
  Future<DashboardResponse> build() async {
    // Checks Hive first; only hits backend if cache is empty
    return await ref.read(getDashboardUseCaseProvider)(forceRefresh: false);
  }

  Future<void> refreshDashboard() async {
    
    if (state.hasError) {
      state = const AsyncLoading();
    }

    state = await AsyncValue.guard(
      () => ref.read(getDashboardUseCaseProvider)(forceRefresh: true),
    );
  }
}