import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/features/reimbursement/data/models/submit_reimbursement_request.dart';
import 'package:oceanic/features/reimbursement/data/models/submit_reimbursement_response.dart';
import 'package:oceanic/core/network/network_exception.dart';

class ReimbursementRemoteDataSource {
  final ApiClient apiClient;

  ReimbursementRemoteDataSource(this.apiClient);

  // Nothing here is printed: the claim holds bank and medical details.
  Future<SubmitReimbursementResponse> submitReimbursement(
    SubmitReimbursementRequest request,
  ) async {
    final notes = request.enrolleeNotes?.trim() ?? '';

    final formData = FormData.fromMap({
      'reimbursement_code': request.reimbursementCode.trim(),

      // Avoid sending 50000.0 for 50000
      'amount': request.amount % 1 == 0
          ? request.amount.toInt().toString()
          : request.amount.toStringAsFixed(2),

      'account_number': request.accountNumber.trim(),
      'bank_name': request.bankName.trim(),
      'account_name': request.accountName.trim(),
      if (notes.isNotEmpty) 'enrollee_notes': notes,
      'items': jsonEncode(request.items.map((item) => item.toJson()).toList()),
    });

    // Every file uses the same name. The server reads them as a list.
    for (final path in request.documentPaths) {
      formData.files.add(
        MapEntry(
          'documents',
          await MultipartFile.fromFile(path, filename: path.split('/').last),
        ),
      );
    }
    try {
      final response = await apiClient.postFormData(
        '/reimbursement/submit',
        body: formData,
      );
      return SubmitReimbursementResponse.fromJson(response.data);
    } on DioException catch (e) {
      // The claim may have been saved, so do not suggest sending it again.
      if (e.type == DioExceptionType.receiveTimeout) {
        throw NetworkException(
          'We could not confirm your claim. '
          'Please check with support before sending it again.',
        );
      }
      throw NetworkException.fromDio(e);
    }
   
  }
}
