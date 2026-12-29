import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oceanic/features/policy/data/models/policy_model.dart';
import 'package:oceanic/features/policy/data/models/policy_overview.dart';

import 'package:oceanic/features/policy/presentation/provider/policy_provider.dart';
import 'package:oceanic/features/policy/presentation/state/policy_state.dart';

class PolicyViewModel extends Notifier<PolicyState> {
  bool _disposed = false;
  int _loadSequence = 0;
  String? _ownerId;

  @override
  PolicyState build() {
    // Runs again whenever a different person logs in.
    _ownerId = ref.watch(policyOwnerIdProvider);
    _disposed = false;

    // Answers still on their way for the last person are ignored.
    _loadSequence++;

    ref.onDispose(() {
      _disposed = true;
    });

    if (_ownerId == null) return const PolicyState();

    Future.microtask(() => loadPolicy());
    return const PolicyState(isLoading: true);
  }

  // =====================================================
  // LOAD COMPLETE POLICY OVERVIEW
  // =====================================================

  /// Shows the copy saved on the phone straight away, if there is one, then
  /// always asks the server for the latest. [forceRefresh] skips the saved copy.
  Future<void> loadPolicy({bool forceRefresh = false}) async {
    if (_disposed || _ownerId == null) return;

    final requestId = ++_loadSequence;

    if (state.overview == null) {
      final saved = forceRefresh ? null : _savedOverview();
      state = saved == null
          ? state.copyWith(isLoading: true, error: null)
          : _stateFrom(saved);
    }

    try {
      final overview = await ref
          .read(getPolicyOverviewUseCaseProvider)
          .call(forceRefresh: true);

      if (_disposed || requestId != _loadSequence) return;
      state = _stateFrom(overview);
    } catch (error) {
      if (_disposed || requestId != _loadSequence) return;

      // Offline: keep showing what is already on the screen.
      if (state.overview == null) {
        state = state.copyWith(isLoading: false, error: error.toString());
      }
    }
  }

  PolicyOverviewModel? _savedOverview() {
    try {
      return ref.read(policyLocalDatasourceProvider).getCachedPolicyOverview();
    } catch (_) {
      // Saved by an older version of the app. The server's copy replaces it.
      return null;
    }
  }

  PolicyState _stateFrom(PolicyOverviewModel overview) {
    return PolicyState(
      policy: _buildLegacyPolicy(overview),
      utilization: overview.utilization,
      dependants: overview.dependants,
      card: overview.memberCard,
      overview: overview,
      benefits: overview.benefits,
    );
  }

  // =====================================================
  // REFRESH BENEFITS INDEPENDENTLY
  // =====================================================

  Future<void> loadBenefits({bool forceRefresh = false}) async {
    if (_disposed || _ownerId == null) return;

    final ownerId = _ownerId;
    state = state.copyWith(isLoadingBenefits: true, benefitsError: null);

    try {
      final benefits = await ref
          .read(getBenefitsUseCaseProvider)
          .call(forceRefresh: forceRefresh);

      if (_disposed || ownerId != _ownerId) return;

      state = state.copyWith(
        isLoadingBenefits: false,
        benefits: benefits,
        benefitsError: null,
      );
    } catch (error) {
      if (_disposed || ownerId != _ownerId) return;

      state = state.copyWith(
        isLoadingBenefits: false,
        benefitsError: error.toString(),
      );
    }
  }

  // =====================================================
  // CONVERT OVERVIEW TO EXISTING POLICY MODEL
  // =====================================================

  PolicyModel? _buildLegacyPolicy(PolicyOverviewModel overview) {
    final member = overview.member;
    final plan = overview.plan;
    final policy = overview.policy;

    final dateJoined = member.dateJoined;

    if (dateJoined == null) {
      return null;
    }

    return PolicyModel(
      memberId: member.memberId,
      firstName: member.firstName,
      lastName: member.lastName,
      status: member.status,
      policyNumber: policy.policyNumber,
      dateJoined: dateJoined,
      planName: plan?.name,
      basePlanName: plan?.basePlanName,
      hospitalTier: plan?.hospitalTier,
      planVariant: plan?.variantType,
      corporatePolicyId: policy.corporatePolicyId,
      corporatePolicyActive: policy.corporatePolicyActive,
      startDate: policy.startDate,
      endDate: policy.endDate,
    );
  }
}
