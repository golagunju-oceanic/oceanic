import '../../../../core/network/api_client.dart';
import '../models/dashboard_response.dart';

class DashboardRemoteDatasource {
  DashboardRemoteDatasource(this._apiClient);

  final ApiClient _apiClient;

  /// Fetches raw JSON map from backend so we can store it directly in Hive
  Future<Map<String, dynamic>> getDashboardRaw() async {
    final response = await _apiClient.get("/dashboard");
    return Map<String, dynamic>.from(response.data);
  }

  /// Keep this if anything else calls it directly
  Future<DashboardResponse> getDashboard() async {
    final raw = await getDashboardRaw();
    return DashboardResponse.fromJson(raw);
  }
}
