import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/core/network/dio_provider.dart';
import 'package:oceanic/core/services/secure_storage_service.dart';
import 'package:oceanic/core/cache/hive_cache_service.dart';

final hiveCacheServiceProvider = Provider<HiveCacheService>((ref) {
  return HiveCacheService.instance;
});

// import '../network/api_client.dart';
// import '../network/dio_provider.dart';
// import '../services/secure_storage_service.dart';

final flutterStorageProvider =
    Provider(
  (_) => const FlutterSecureStorage(),
);

final secureStorageProvider =
    Provider(
  (ref) => SecureStorageService(
    ref.read(
      flutterStorageProvider,
    ),
  ),
);

final apiClientProvider =
    Provider(
  (ref) => ApiClient(
    ref.read(dioProvider),
  ),
);