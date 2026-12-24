import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/core/services/notification_device_service.dart';
import 'package:oceanic/features/auth/data/data_source/auth_remote_datasource.dart';
import 'package:oceanic/features/auth/domain/repositories/auth_repository.dart';
import 'package:oceanic/features/auth/domain/repositories/auth_repository_impl.dart';
import 'package:oceanic/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:oceanic/features/auth/domain/usecases/login_usecase.dart';
import 'package:oceanic/features/auth/domain/usecases/me_usecase.dart';
import 'package:oceanic/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:oceanic/features/auth/domain/usecases/verify_otp_usecase.dart';
import 'package:oceanic/features/auth/presentations/state/auth_state.dart';
import 'package:oceanic/features/auth/presentations/viewModel/auth_view_model.dart';

// Secure Storage Provider
final secureStorageProvider = Provider((ref) => const FlutterSecureStorage());

// Remote Data Source Provider
final authRemoteDataSourceProvider = Provider(
  (ref) => AuthRemoteDataSource(ref.read(apiClientProvider)),
);

// Repository Provider
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.read(authRemoteDataSourceProvider)),
);

// Use Cases Providers
final loginUseCaseProvider = Provider(
  (ref) => LoginUseCase(ref.read(authRepositoryProvider)),
);


final meUseCaseProvider = Provider(
  (ref) => MeUsecase(ref.read(authRepositoryProvider)),
);

final forgotPasswordUseCaseProvider = Provider(
  (ref) => ForgotPasswordUsecase(ref.read(authRepositoryProvider)),
);

final verifyOtpUseCaseProvider = Provider(
  (ref) => VerifyOtpUseCase(ref.read(authRepositoryProvider)),
);

final resetPasswordUseCaseProvider = Provider(
  (ref) => ResetPasswordUseCase(ref.read(authRepositoryProvider)),
);

// Notification Device Service Provider
final notificationDeviceServiceProvider = Provider<NotificationDeviceService>((ref) {
  final apiClient = ref.read(apiClientProvider);

  final service = NotificationDeviceService(
    registerDevice: (token, platform) async {
      await apiClient.post(
        '/notifications/devices',
        body: {'fcmToken': token, 'platform': platform},
      );
    },
    unregisterDevice: (token) async {
      await apiClient.deleteWithBody(
        '/notifications/devices',
        body: {'fcmToken': token},
      );
    },
  );

  ref.onDispose(service.dispose);
  return service;
});

// Auth State Notifier Provider
final authProvider = NotifierProvider<AuthViewModel, AuthState>(
  AuthViewModel.new,
);