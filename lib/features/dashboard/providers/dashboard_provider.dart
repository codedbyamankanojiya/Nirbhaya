import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/contacts/providers/contacts_provider.dart';
import 'package:nirbhaya/features/dashboard/data/dashboard_api.dart';
import 'package:nirbhaya/features/dashboard/domain/dashboard_model.dart';
import 'package:nirbhaya/features/incidents/providers/incidents_provider.dart';
import 'package:nirbhaya/features/sos/data/sos_repository.dart';

final dashboardApiProvider = Provider<DashboardApi>((ref) {
  return DashboardApi(ref.watch(apiClientProvider));
});

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, AsyncValue<UserStats>>((ref) {
  final contactsCount = ref.watch(contactsProvider).valueOrNull?.length ?? 0;
  final incidentsCount = ref.watch(incidentsProvider).valueOrNull?.length ?? 0;
  return DashboardNotifier(
    ref.watch(dashboardApiProvider),
    localContactsCount: contactsCount,
    localIncidentsCount: incidentsCount,
  );
});

class DashboardNotifier extends StateNotifier<AsyncValue<UserStats>> {
  final DashboardApi _dashboardApi;
  final int localContactsCount;
  final int localIncidentsCount;

  DashboardNotifier(
    this._dashboardApi, {
    required this.localContactsCount,
    required this.localIncidentsCount,
  }) : super(const AsyncValue.loading()) {
    loadStats();
  }

  Future<void> loadStats() async {
    int localSosCount = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      localSosCount = prefs.getInt(SosRepository.sosCountKey) ?? 0;
    } catch (_) {}

    final localStats = UserStats(
      sosCount: localSosCount,
      incidentsCount: localIncidentsCount,
      contactsCount: localContactsCount,
    );

    state = AsyncValue.data(localStats);

    try {
      final response =
          await _dashboardApi.getUserStats().timeout(const Duration(seconds: 3));
      if (response.success && response.data is Map<String, dynamic>) {
        final remote = UserStats.fromJson(response.data as Map<String, dynamic>);
        state = AsyncValue.data(remote);
      }
    } catch (_) {
      // Keep local computed stats cleanly without displaying failure card
    }
  }
}
