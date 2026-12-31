import 'package:dio/dio.dart';

/// Makes every network error in the app read as plain words.
///
/// Screens show `error.toString()`. This changes what that says, so all of
/// them improve at once. Call it once, at the start of main().
void useFriendlyErrors() {
  DioException.readableStringBuilder = friendlyMessage;
}

String friendlyMessage(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.connectionError:
      return "We can't reach Oceanic Health right now. Check your internet "
          'connection and try again.';
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'This is taking longer than usual. Please try again.';
    case DioExceptionType.cancel:
      return 'Cancelled.';
    case DioExceptionType.badCertificate:
      return "We couldn't make a secure connection. Try another network.";
    default:
      return _fromResponse(error.response);
  }
}

String _fromResponse(Response<dynamic>? response) {
  final fromServer = _serverMessage(response?.data);
  if (fromServer != null) return fromServer;

  final status = response?.statusCode ?? 0;
  if (status == 401) return 'Your session has ended. Please sign in again.';
  if (status == 403) return "You don't have access to this.";
  if (status == 404) return "We couldn't find what you were looking for.";
  if (status == 413) return 'This file is too large.';
  if (status == 429) {
    return 'Too many tries. Please wait a few minutes and try again.';
  }
  if (status >= 500) {
    return "This isn't available right now. Please try again in a few minutes.";
  }
  return 'Something went wrong. Please try again.';
}

/// The server's own words, if they were written for people to read.
String? _serverMessage(dynamic data) {
  if (data is! Map) return null;
  for (final key in ['message', 'detail', 'error']) {
    final value = data[key];
    if (value is! String) continue;
    final text = value.trim();
    if (text.isEmpty || text.length > 200 || _isTechnical.hasMatch(text)) {
      continue;
    }
    return text;
  }
  return null;
}

final _isTechnical = RegExp(
  r'prisma|exception|stack|undefined|null|ECONN|ETIMEDOUT|<html|status code|'
  r'invocation|syntax error|internal server error',
  caseSensitive: false,
);
