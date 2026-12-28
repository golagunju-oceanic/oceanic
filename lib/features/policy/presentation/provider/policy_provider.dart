import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart'
    show authProvider;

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

/// The enrollee who is logged in now, or null when nobody is, or when it is a
/// doctor (doctors have no policy).
///
/// Everything below watches this, so when a different person logs in, the
/// last person's policy is dropped and the new person's is loaded.
final policyOwnerIdProvider = Provider<String?>((ref) {
  final user = ref.watch(authProvider).user;
  if (user == null || user.role.toUpperCase() == 'DOCTOR') return null;
  return '${user.id}';
});

final policyLocalDatasourceProvider = Provider<PolicyLocalDatasource>((ref) {
  return PolicyLocalDatasource(
    ref.read(hiveCacheServiceProvider),
    ownerId: ref.watch(policyOwnerIdProvider) ?? 'signed_out',
  );
});

final policyRepositoryProvider = Provider<PolicyRepository>((ref) {
  return PolicyRepositoryImpl(
    ref.watch(policyRemoteDatasourceProvider),
    ref.watch(policyLocalDatasourceProvider),
  );
});

final getPolicyUseCaseProvider = Provider<GetPolicyUsecase>((ref) {
  return GetPolicyUsecase(ref.watch(policyRepositoryProvider));
});

final getUtilizationUseCaseProvider = Provider<GetUtilizationUseCase>((ref) {
  return GetUtilizationUseCase(ref.watch(policyRepositoryProvider));
});

final getDependantsUseCaseProvider = Provider<GetDependantsUseCase>((ref) {
  return GetDependantsUseCase(ref.watch(policyRepositoryProvider));
});

final getPolicyCardUseCaseProvider = Provider<GetPolicyCardUseCase>((ref) {
  return GetPolicyCardUseCase(ref.watch(policyRepositoryProvider));
});

final getPolicyOverviewUseCaseProvider = Provider<GetPolicyOverviewUseCase>((
  ref,
) {
  return GetPolicyOverviewUseCase(ref.watch(policyRepositoryProvider));
});

final getBenefitsUseCaseProvider = Provider<GetBenefitsUseCase>((ref) {
  return GetBenefitsUseCase(ref.watch(policyRepositoryProvider));
});

final policyProvider = NotifierProvider<PolicyViewModel, PolicyState>(
  PolicyViewModel.new,
);
