import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/authorization/presentation/provider/authorization_provider.dart'
    show authorizationDetailProvider, authorizationListProvider;
import 'package:oceanic/features/dashboard/presentation/providers/dashboard_provider.dart'
    show dashboardViewModelProvider;
import 'package:oceanic/features/doctor/presentation/providers/doctor_providers.dart'
    show doctorViewModelProvider;
import 'package:oceanic/features/health_provider/presentation/provider/provider_provider.dart'
    show providerNotifierProvider;
import 'package:oceanic/features/healthrecords/presentation/provider/health_record_provider.dart'
    show healthRecordsProvider;
import 'package:oceanic/features/medical-request/presentation/provider/medication_provider.dart'
    show medicationViewModelProvider;
import 'package:oceanic/features/reimbursement/Presentation/provider/reimbursement_provider.dart'
    show reimbursementViewModelProvider;
import 'package:oceanic/features/wellness/presentation/providers/wellness_provider.dart'
    show wellnessBenefitsProvider;
import 'package:oceanic/main.dart' show navigatorKey;

/// Erases what the server's replies left on this phone: dashboard, policy and
/// anything else kept for quick loading. It is all downloaded again at login.
Future<void> clearSavedData() async {
  try {
    await HiveCacheService.instance.clearAll();
  } catch (error) {
    // Never stop someone logging in or out because of this.
    debugPrint('Saved data was not cleared: $error');
  }
}

/// Empties screens the last person opened, which stay in memory until the app
/// is closed. Called at login, when none of them is showing.
void clearScreens() {
  final context = navigatorKey.currentContext;
  if (context == null) return;

  ProviderScope.containerOf(context, listen: false)
    ..invalidate(dashboardViewModelProvider)
    ..invalidate(authorizationListProvider)
    ..invalidate(authorizationDetailProvider)
    ..invalidate(healthRecordsProvider)
    ..invalidate(medicationViewModelProvider)
    ..invalidate(reimbursementViewModelProvider)
    ..invalidate(wellnessBenefitsProvider)
    ..invalidate(providerNotifierProvider)
    ..invalidate(doctorViewModelProvider);
}
