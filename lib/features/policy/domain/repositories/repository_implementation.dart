import 'package:oceanic/features/policy/data/datasource/policy_local_datasource.dart';
import 'package:oceanic/features/policy/data/datasource/policy_remote_datasource.dart';
import 'package:oceanic/features/policy/data/models/dependant_model.dart';
import 'package:oceanic/features/policy/data/models/member_card_model.dart';
import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/models/utilization_model.dart';
import 'package:oceanic/features/policy/data/repositories/policy_respository.dart';

class PolicyRepositoryImpl implements PolicyRepository {
  final PolicyRemoteDatasource remoteDatasource;
  final PolicyLocalDatasource localDatasource;

  PolicyRepositoryImpl(this.remoteDatasource, this.localDatasource);

  @override
  Future<PolicyModel> getPolicy({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedPolicy();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getPolicyRaw();
    await localDatasource.cachePolicy(raw);
    return localDatasource.getCachedPolicy()!;
  }

  @override
  Future<PolicyOverviewModel> getPolicyOverview({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedPolicyOverview();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getPolicyOverviewRaw();
    await localDatasource.cachePolicyOverview(raw);
    return localDatasource.getCachedPolicyOverview()!;
  }

  @override
  Future<PolicyBenefitsModel> getBenefits({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedBenefits();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getBenefitsRaw();
    await localDatasource.cacheBenefits(raw);
    return localDatasource.getCachedBenefits()!;
  }

  @override
  Future<UtilizationModel> getUtilization({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedUtilization();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getUtilizationRaw();
    await localDatasource.cacheUtilization(raw);
    return localDatasource.getCachedUtilization()!;
  }

  @override
  Future<List<DependantModel>> getDependants({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedDependants();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getDependantsRaw();
    await localDatasource.cacheDependants(raw);
    return localDatasource.getCachedDependants()!;
  }

  @override
  Future<MemberCardModel> getMemberCard({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedMemberCard();
      if (cached != null) return cached;
    }
    final raw = await remoteDatasource.getMemberCardRaw();
    await localDatasource.cacheMemberCard(raw);
    return localDatasource.getCachedMemberCard()!;
  }
}