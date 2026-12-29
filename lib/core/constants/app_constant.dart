class AppConstants {
  AppConstants._();

  static const appName = "Oceanic Health";
  static const connectTimeout = Duration(seconds: 15);
  static const timeout = Duration(seconds: 30);

  // Several documents on slow mobile data. The server itself waits up to
  // 2 minutes for the ERP, so the app must wait a little longer than that.
  static const uploadSendTimeout = Duration(minutes: 5);
  static const uploadReceiveTimeout = Duration(seconds: 150);
}
