import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/repositories/policy_respository.dart';

class GetPolicyOverviewUseCase {
  final PolicyRepository repository;

  GetPolicyOverviewUseCase(this.repository);

  Future<PolicyOverviewModel> call({bool forceRefresh = false}) {
    return repository.getPolicyOverview(forceRefresh: forceRefresh);
  }
}