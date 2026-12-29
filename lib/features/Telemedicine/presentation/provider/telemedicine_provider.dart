import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:oceanic/core/provider/core_provider.dart'; // Contains apiClientProvider & dioProvider
import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_remote_data_source.dart';
import 'package:oceanic/features/Telemedicine/data/repository/telemedicine_repository_impl.dart';
import 'package:oceanic/features/Telemedicine/domain/repository/telemedicine_repository.dart';
import 'package:oceanic/features/Telemedicine/domain/usecase/telemidicine_usecase.dart';
import '../viewmodel/telemedicine_viewmodel.dart';

// Uses your app's core apiClientProvider:
final telemedicineRemoteDataSourceProvider =
    Provider<TelemedicineRemoteDataSource>((ref) {
      final client = ref.watch(apiClientProvider);
      return TelemedicineRemoteDataSourceImpl(client);
    });

final telemedicineRepositoryProvider = Provider<TelemedicineRepository>((ref) {
  final remote = ref.watch(telemedicineRemoteDataSourceProvider);
  return TelemedicineRepositoryImpl(remote);
});

final telemedicineUseCaseProvider = Provider<TelemedicineUseCase>((ref) {
  final repo = ref.watch(telemedicineRepositoryProvider);
  return TelemedicineUseCase(repo);
});

final telemedicineViewModelProvider =
    ChangeNotifierProvider<TelemedicineViewModel>((ref) {
      final useCase = ref.watch(telemedicineUseCaseProvider);
      return TelemedicineViewModel(useCase);
    });
