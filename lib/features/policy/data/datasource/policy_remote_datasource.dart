import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/features/policy/data/models/dependant_model.dart';
import 'package:oceanic/features/policy/data/models/member_card_model.dart';
import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/models/utilization_model.dart';

class PolicyRemoteDatasource {
  final ApiClient apiClient;

  PolicyRemoteDatasource(this.apiClient);

  Future<Map<String, dynamic>> getPolicyRaw() async {
    try {
      final response = await apiClient.get("/policies");
      return Map<String, dynamic>.from(response.data["data"] as Map);
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get policy failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<PolicyModel> getPolicy() async =>
      PolicyModel.fromJson(await getPolicyRaw());

  Future<Map<String, dynamic>> getPolicyOverviewRaw() async {
    try {
      final response = await apiClient.get("/policies/overview");
      return Map<String, dynamic>.from(response.data["data"] as Map);
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get overview failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<PolicyOverviewModel> getPolicyOverview() async =>
      PolicyOverviewModel.fromJson(await getPolicyOverviewRaw());

  Future<Map<String, dynamic>> getBenefitsRaw() async {
    try {
      final response = await apiClient.get("/policies/benefits");
      return Map<String, dynamic>.from(response.data["data"] as Map);
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get benefits failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<PolicyBenefitsModel> getBenefits() async =>
      PolicyBenefitsModel.fromJson(await getBenefitsRaw());

  Future<Map<String, dynamic>> getUtilizationRaw() async {
    try {
      final response = await apiClient.get("/policies/utilization");
      return Map<String, dynamic>.from(response.data["data"] as Map);
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get utilization failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<UtilizationModel> getUtilization() async =>
      UtilizationModel.fromJson(await getUtilizationRaw());

  Future<List<dynamic>> getDependantsRaw() async {
    try {
      final response = await apiClient.get("/policies/dependants");
      return response.data["data"] as List;
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get dependants failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<List<DependantModel>> getDependants() async {
    final data = await getDependantsRaw();
    return data
        .map(
          (item) =>
              DependantModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getMemberCardRaw() async {
    try {
      final response = await apiClient.get("/policies/card");
      return Map<String, dynamic>.from(response.data["data"] as Map);
    } on DioException catch (e) {
      debugPrint(
        "[POLICY] Get member card failed: ${e.response?.statusCode} - ${e.message}",
      );
      rethrow;
    }
  }

  Future<MemberCardModel> getMemberCard() async =>
      MemberCardModel.fromJson(await getMemberCardRaw());
}
