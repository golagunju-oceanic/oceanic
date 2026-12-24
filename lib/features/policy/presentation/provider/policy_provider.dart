import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oceanic/core/provider/core_provider.dart';

import 'package:oceanic/features/policy/data/datasource/policy_local_datasource.dart';
import 'package:oceanic/features/policy/data/datasource/policy_remote_datasource.dart';
import 'package:oceanic/features/policy/data/repositories/policy_respository.dart';
import 'package:oceanic/features/policy/domain/repositories/repository_implementation.dart';

import 'package:oceanic/features/policy/domain/usecase/get_policy_usecase.dart';
import 'package:oceanic/features/policy/domain/usecase/get_utilization_usecase.dart';
import 'package:oceanic/features/policy/domain/usecase/get_dependants_usecase.dart';
import 'package:oceanic/features/policy/domain/usecase/get_card_usecase.dart';
import 'package:oceanic/features/policy/domain/usecase/get_policy_overview_usecase.dart';
import 'package:oceanic/features/policy/domain/usecase/get_benefits_usecase.dart';

import 'package:oceanic/features/policy/presentation/state/policy_state.dart';
import 'package:oceanic/features/policy/presentation/viewmodel/policy_view_model.dart';

final policyRemoteDatasourceProvider = Provider<PolicyRemoteDatasource>((ref) {
  return PolicyRemoteDatasource(ref.read(apiClientProvider));
});

final policyLocalDatasourceProvider = Provider<PolicyLocalDatasource>((ref) {
  return PolicyLocalDatasource(ref.read(hiveCacheServiceProvider));
});

final policyRepositoryProvider = Provider<PolicyRepository>((ref) {
  return PolicyRepositoryImpl(
    ref.read(policyRemoteDatasourceProvider),
    ref.read(policyLocalDatasourceProvider),
  );
});

final getPolicyUseCaseProvider = Provider<GetPolicyUsecase>((ref) {
  return GetPolicyUsecase(ref.read(policyRepositoryProvider));
});

final getUtilizationUseCaseProvider = Provider<GetUtilizationUseCase>((ref) {
  return GetUtilizationUseCase(ref.read(policyRepositoryProvider));
});

final getDependantsUseCaseProvider = Provider<GetDependantsUseCase>((ref) {
  return GetDependantsUseCase(ref.read(policyRepositoryProvider));
});

final getPolicyCardUseCaseProvider = Provider<GetPolicyCardUseCase>((ref) {
  return GetPolicyCardUseCase(ref.read(policyRepositoryProvider));
});

final getPolicyOverviewUseCaseProvider = Provider<GetPolicyOverviewUseCase>((
  ref,
) {
  return GetPolicyOverviewUseCase(ref.read(policyRepositoryProvider));
});

final getBenefitsUseCaseProvider = Provider<GetBenefitsUseCase>((ref) {
  return GetBenefitsUseCase(ref.read(policyRepositoryProvider));
});

final policyProvider = NotifierProvider<PolicyViewModel, PolicyState>(
  PolicyViewModel.new,
);
