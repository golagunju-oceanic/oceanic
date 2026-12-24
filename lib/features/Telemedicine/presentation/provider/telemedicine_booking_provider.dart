import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:oceanic/features/Telemedicine/data/repository/telemedicine_repository_impl.dart';
import 'package:oceanic/features/Telemedicine/domain/repository/telemedicine_booking_repository.dart';
import 'package:oceanic/features/Telemedicine/domain/usecase/telemedicine_booking_usecase.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/viewmodel/telemedicine_booking_viewmodel.dart';

final telemedicineBookingRepositoryProvider =
    Provider<TelemedicineBookingRepository>((ref) {
      final remote = ref.watch(telemedicineRemoteDataSourceProvider);
      return TelemedicineRepositoryImpl(remote);
    });

final telemedicineBookingUseCaseProvider = Provider<TelemedicineBookingUseCase>(
  (ref) {
    final repository = ref.watch(telemedicineBookingRepositoryProvider);
    return TelemedicineBookingUseCase(repository);
  },
);

final telemedicineBookingViewModelProvider =
    ChangeNotifierProvider<TelemedicineBookingViewModel>((ref) {
      final useCase = ref.watch(telemedicineBookingUseCaseProvider);
      return TelemedicineBookingViewModel(useCase);
    });
