import 'package:oceanic/features/policy/data/models/policy_overview.dart';
import 'package:oceanic/features/policy/data/repositories/policy_respository.dart';

class GetBenefitsUseCase {
  final PolicyRepository repository;

  GetBenefitsUseCase(this.repository);

  Future<PolicyBenefitsModel> call({bool forceRefresh = false}) {
    return repository.getBenefits(forceRefresh: forceRefresh);
  }
}
