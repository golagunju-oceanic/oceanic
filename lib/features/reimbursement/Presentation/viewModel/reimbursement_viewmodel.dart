import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oceanic/features/reimbursement/Presentation/provider/reimbursement_repository_provider.dart';
import 'package:oceanic/features/reimbursement/data/models/submit_reimbursement_request.dart';

import '../state/reimbursement_state.dart';

class ReimbursementViewModel extends Notifier<ReimbursementState> {
  @override
  ReimbursementState build() => const ReimbursementState();

  Future<void> submitReimbursement(SubmitReimbursementRequest request) async {
    // A second tap must never send a second claim.
    if (state.isLoading) return;

    state = state.copyWith(
      isLoading: true,
      isSuccess: false,
      errorMessage: null,
    );

    try {
      final response = await ref
          .read(reimbursementRepositoryProvider)
          .submitReimbursement(request);

      state = state.copyWith(
        isLoading: false,
        isSuccess: true,
        response: response,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isSuccess: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}
