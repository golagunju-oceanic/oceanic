import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_constant.dart';
import '../constants/app_constant.dart';
import 'package:oceanic/core/provider/core_provider.dart';

final dioProvider = Provider<Dio>((ref) {
  final secureStorage = ref.read(secureStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.timeout,
      sendTimeout: AppConstants.timeout,
      contentType: Headers.jsonContentType,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await secureStorage.read("token");
        if (token != null && token.isNotEmpty) {
          options.headers["Authorization"] = "Bearer $token";
        }
        handler.next(options);
      },
    ),
  );

  // Only while developing. Never log headers or bodies: they hold the login
  // token, passwords, bank details and medical records.
  if (kDebugMode) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          debugPrint(
            '${response.requestOptions.method} '
            '${response.requestOptions.path} ${response.statusCode}',
          );
          handler.next(response);
        },
        onError: (error, handler) {
          debugPrint(
            '${error.requestOptions.method} ${error.requestOptions.path} '
            'failed: ${error.response?.statusCode ?? error.type.name}',
          );
          handler.next(error);
        },
      ),
    );
  }

  return dio;
});