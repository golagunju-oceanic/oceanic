import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/doctor/data/datasource/doctor_remote_datasource.dart';
import 'package:oceanic/features/doctor/data/repositories/doctor_repository_impl.dart';
import 'package:oceanic/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:oceanic/features/doctor/domain/usecases/doctor_usecase.dart';
import '../viewmodel/doctor_viewmodel.dart';

final doctorRemoteDataSourceProvider = Provider<DoctorRemoteDataSource>((ref) {
  
  final client = ref.watch(apiClientProvider);
  return DoctorRemoteDataSourceImpl(client);
});

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  final remote = ref.watch(doctorRemoteDataSourceProvider);
  return DoctorRepositoryImpl(remote);
});

final doctorUseCaseProvider = Provider<DoctorUseCase>((ref) {
  final repo = ref.watch(doctorRepositoryProvider);
  return DoctorUseCase(repo);
});

final doctorViewModelProvider = ChangeNotifierProvider<DoctorViewModel>((ref) {
  final useCase = ref.watch(doctorUseCaseProvider);
  return DoctorViewModel(useCase);
});