import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/policy/data/models/dependant_model.dart';
import 'package:oceanic/features/policy/data/models/member_card_model.dart';
import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/models/utilization_model.dart';

/// Policy data saved on the phone.
///
/// Every key ends with the enrollee's id, so one person can never be shown
/// the copy saved for someone else who used the same phone.
class PolicyLocalDatasource {
  PolicyLocalDatasource(this._cacheService, {required String ownerId})
    : _ownerId = ownerId;

  final HiveCacheService _cacheService;
  final String _ownerId;

  String _key(String name) => '${name}_$_ownerId';

  static const String _policyKey = 'policy_details_cache';
  static const String _overviewKey = 'policy_overview_cache';
  static const String _benefitsKey = 'policy_benefits_cache';
  static const String _utilizationKey = 'policy_utilization_cache';
  static const String _dependantsKey = 'policy_dependants_cache';
  static const String _cardKey = 'policy_card_cache';

  // ---------------- POLICY ----------------
  PolicyModel? getCachedPolicy() {
    final json = _cacheService.getJson(_key(_policyKey));
    if (json == null) return null;
    return PolicyModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cachePolicy(Map<String, dynamic> data) =>
      _cacheService.save(_key(_policyKey), data);

  // ---------------- POLICY OVERVIEW ----------------
  PolicyOverviewModel? getCachedPolicyOverview() {
    final json = _cacheService.getJson(_key(_overviewKey));
    if (json == null) return null;
    return PolicyOverviewModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cachePolicyOverview(Map<String, dynamic> data) =>
      _cacheService.save(_key(_overviewKey), data);

  // ---------------- BENEFITS ----------------
  PolicyBenefitsModel? getCachedBenefits() {
    final json = _cacheService.getJson(_key(_benefitsKey));
    if (json == null) return null;
    return PolicyBenefitsModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheBenefits(Map<String, dynamic> data) =>
      _cacheService.save(_key(_benefitsKey), data);

  // ---------------- UTILIZATION ----------------
  UtilizationModel? getCachedUtilization() {
    final json = _cacheService.getJson(_key(_utilizationKey));
    if (json == null) return null;
    return UtilizationModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheUtilization(Map<String, dynamic> data) =>
      _cacheService.save(_key(_utilizationKey), data);

  // ---------------- DEPENDANTS ----------------
  List<DependantModel>? getCachedDependants() {
    final json = _cacheService.getJson(_key(_dependantsKey));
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
      _cacheService.save(_key(_dependantsKey), data);

  // ---------------- MEMBER CARD ----------------
  MemberCardModel? getCachedMemberCard() {
    final json = _cacheService.getJson(_key(_cardKey));
    if (json == null) return null;
    return MemberCardModel.fromJson(Map<String, dynamic>.from(json as Map));
  }

  Future<void> cacheMemberCard(Map<String, dynamic> data) =>
      _cacheService.save(_key(_cardKey), data);
}
