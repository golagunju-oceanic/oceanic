import 'package:dio/dio.dart';

class NetworkException implements Exception {
  final String message;

  NetworkException(this.message);

  factory NetworkException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(
          'Could not connect. Check your internet and try again',
        );
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException('This is taking too long. Please try again');
      case DioExceptionType.badResponse:
        return NetworkException(_fromServer(e.response));
      default:
        return NetworkException('Something went wrong. Please try again');
    }
  }

  static String _fromServer(Response<dynamic>? response) {
    final data = response?.data;
    if (data is Map) {
      final message = data['message'] ?? data['detail'];
      if (message is String && message.isNotEmpty) return message;
    }
    if (response?.statusCode == 413) return 'The files are too large to send';
    return 'Server error. Please try again later';
  }

  @override
  String toString() => message;
}
