import 'package:dio/dio.dart';

import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/core/network/network_exception.dart';
import 'package:oceanic/features/healthrecords/data/models/health_record_model.dart';

class HealthRecordRemoteDatasource {
  final ApiClient apiClient;

  HealthRecordRemoteDatasource(this.apiClient);

  Future<List<Map<String, dynamic>>> getHealthRecordsRaw() async {
    try {
      final response = await apiClient.get('/records');

      final responseData = response.data;

      if (responseData is! Map) {
        throw const FormatException('Invalid health records response.');
      }

      final data = Map<String, dynamic>.from(responseData);
      final rawRecords = data['records'];

      if (rawRecords == null) {
        return [];
      }

      if (rawRecords is! List) {
        throw const FormatException('Health records field is not a list.');
      }

      final records = <Map<String, dynamic>>[];

      for (final item in rawRecords) {
        if (item is! Map) continue;
        records.add(Map<String, dynamic>.from(item));
      }

      return records;
    } on DioException catch (error) {
      throw NetworkException.fromDio(error);
    }
  }

  Future<List<HealthRecordModel>> getHealthRecords() async {
    final raw = await getHealthRecordsRaw();
    return raw.map((json) => HealthRecordModel.fromJson(json)).toList();
  }
}
