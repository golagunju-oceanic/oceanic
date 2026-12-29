import 'package:oceanic/features/policy/data/models/dependant_model.dart';
import 'package:oceanic/features/policy/data/models/member_card_model.dart';
import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/models/utilization_model.dart';

abstract class PolicyRepository {
  Future<PolicyModel> getPolicy({bool forceRefresh = false});
  Future<PolicyOverviewModel> getPolicyOverview({bool forceRefresh = false});
  Future<PolicyBenefitsModel> getBenefits({bool forceRefresh = false});
  Future<UtilizationModel> getUtilization({bool forceRefresh = false});
  Future<List<DependantModel>> getDependants({bool forceRefresh = false});
  Future<MemberCardModel> getMemberCard({bool forceRefresh = false});
}
