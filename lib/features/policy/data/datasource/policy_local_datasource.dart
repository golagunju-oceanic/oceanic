import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/policy/data/models/dependant_model.dart';
import 'package:oceanic/features/policy/data/models/member_card_model.dart';
import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/models/utilization_model.dart';

class PolicyLocalDatasource {
  PolicyLocalDatasource(this._cacheService);

  final HiveCacheService _cacheService;

  static const String _policyKey = 'policy_details_cache';
  static const String _overviewKey = 'policy_overview_cache';
  static const String _benefitsKey = 'policy_benefits_cache';
  static const String _utilizationKey = 'policy_utilization_cache';
  static const String _dependantsKey = 'policy_dependants_cache';
  static const String _cardKey = 'policy_card_cache';

  // ---------------- POLICY ----------------
  PolicyModel? getCachedPolicy() {
    final json = _cacheService.getJson(_policyKey);
    if (json == null) return null;
    return PolicyModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cachePolicy(Map<String, dynamic> data) =>
      _cacheService.save(_policyKey, data);

  // ---------------- POLICY OVERVIEW ----------------
  PolicyOverviewModel? getCachedPolicyOverview() {
    final json = _cacheService.getJson(_overviewKey);
    if (json == null) return null;
    return PolicyOverviewModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cachePolicyOverview(Map<String, dynamic> data) =>
      _cacheService.save(_overviewKey, data);

  // ---------------- BENEFITS ----------------
  PolicyBenefitsModel? getCachedBenefits() {
    final json = _cacheService.getJson(_benefitsKey);
    if (json == null) return null;
    return PolicyBenefitsModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheBenefits(Map<String, dynamic> data) =>
      _cacheService.save(_benefitsKey, data);

  // ---------------- UTILIZATION ----------------
  UtilizationModel? getCachedUtilization() {
    final json = _cacheService.getJson(_utilizationKey);
    if (json == null) return null;
    return UtilizationModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheUtilization(Map<String, dynamic> data) =>
      _cacheService.save(_utilizationKey, data);

  // ---------------- DEPENDANTS ----------------
  List<DependantModel>? getCachedDependants() {
    final json = _cacheService.getJson(_dependantsKey);
    if (json == null) return null;
    final list = json as List;
    return list
        .map(
          (item) =>
              DependantModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<void> cacheDependants(List<dynamic> data) =>
      _cacheService.save(_dependantsKey, data);

  // ---------------- MEMBER CARD ----------------
  MemberCardModel? getCachedMemberCard() {
    final json = _cacheService.getJson(_cardKey);
    if (json == null) return null;
    return MemberCardModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheMemberCard(Map<String, dynamic> data) =>
      _cacheService.save(_cardKey, data);
}
