import 'package:oceanic/features/dashboard/data/models/dashboard_response.dart';
import 'package:oceanic/features/dashboard/data/repositories/dashboard_respiratory.dart';

class GetDashboardUseCase {
  GetDashboardUseCase(this._repository);

  final DashboardRepository _repository;

  Future<DashboardResponse> call({bool forceRefresh = false}) {
    return _repository.getDashboard(forceRefresh: forceRefresh);
  }
}