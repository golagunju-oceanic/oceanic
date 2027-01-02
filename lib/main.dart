import 'package:oceanic/core/theme/app_theme_mode.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/core/constants/theme.dart';
import 'package:oceanic/core/services/notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_ringer.dart';
import 'package:oceanic/features/Telemedicine/presentation/telemedicine_push.dart';
import 'package:oceanic/presentation/features/home/view/splash_screen.dart';

import 'firebase_options.dart';
import 'core/network/friendly_errors.dart';
import 'core/cache/hive_cache_service.dart';
import 'package:flutter/foundation.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ====================================================
// FIREBASE BACKGROUND HANDLER
// ====================================================

/// Runs without the app's screens, even when the app is closed.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (CallRinger.isCallPush(message.data)) {
    await CallRinger.handlePush(message.data);
  }
}

// ====================================================
// MAIN
// ====================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppThemeMode.instance.load();
  useFriendlyErrors();


   await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  await HiveCacheService.instance.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      // First, so that no accepted call or tapped notification is missed.
      await TelemedicinePush.instance.start();
      await NotificationService.instance.initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeMode.instance.mode,
          builder: (context, mode, _) => MaterialApp(
          navigatorKey: navigatorKey,

          scaffoldMessengerKey:
              NotificationService.instance.scaffoldMessengerKey,

          debugShowCheckedModeBanner: false,

          theme: lightTheme(),
          darkTheme: darkTheme(),
          themeMode: mode,

          home: const SplashScreen(),
        ),
        );
      },
    );
  }
}
