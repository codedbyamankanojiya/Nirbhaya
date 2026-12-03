import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/core/services/firebase_sync_service.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/incidents/data/incidents_api.dart';
import 'package:nirbhaya/features/incidents/domain/incident_model.dart';

final incidentsApiProvider = Provider<IncidentsApi>((ref) {
  return IncidentsApi(ref.watch(apiClientProvider));
});

class IncidentsNotifier extends StateNotifier<AsyncValue<List<Incident>>> {
  final IncidentsApi _api;
  final FirebaseSyncService _firebaseSync = FirebaseSyncService();
  static const String cacheKey = 'cached_incidents';

  IncidentsNotifier(this._api) : super(const AsyncValue.loading()) {
    loadIncidents();
  }

  Future<List<Incident>> _readLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((e) => Incident.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _writeLocalCache(List<Incident> incidents) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(incidents.map((i) => i.toJson()).toList());
      await prefs.setString(cacheKey, encoded);
    } catch (_) {}
  }

  Future<void> loadIncidents() async {
    final cached = await _readLocalCache();
    if (cached.isNotEmpty) {
      state = AsyncValue.data(cached);
    } else if (!state.hasValue) {
      state = const AsyncValue.loading();
    }

    try {
      final response = await _api.getMyIncidents().timeout(const Duration(seconds: 3));
      if (response.success && response.data is List) {
        final List<dynamic> data = response.data as List<dynamic>;
        final incidents =
            data.map((json) => Incident.fromJson(json as Map<String, dynamic>)).toList();
        await _writeLocalCache(incidents);
        state = AsyncValue.data(incidents);
        return;
      }
    } catch (_) {
      // Offline-first fallback: serve local cached incidents without failing
    }

    state = AsyncValue.data(cached);
  }

  Future<void> createIncident({
    required String title,
    required String description,
    required String category,
    double? latitude,
    double? longitude,
    bool isAnonymous = false,
    List<String>? mediaIds,
  }) async {
    final now = DateTime.now();
    Incident created = Incident(
      id: 'inc_${now.millisecondsSinceEpoch}',
      userId: 'local_user',
      title: title,
      description: description,
      category: category,
      latitude: latitude,
      longitude: longitude,
      isAnonymous: isAnonymous,
      status: 'REPORTED',
      createdAt: now,
      updatedAt: now,
    );

    try {
      final response = await _api
          .createIncident(
            title: title,
            description: description,
            category: category,
            latitude: latitude,
            longitude: longitude,
            isAnonymous: isAnonymous,
            mediaIds: mediaIds,
          )
          .timeout(const Duration(seconds: 3));
      if (response.success && response.data is Map<String, dynamic>) {
        created = Incident.fromJson(response.data as Map<String, dynamic>);
      }
    } catch (_) {
      // Save locally & sync to Firestore if backend isn't running
    }

    final current = await _readLocalCache();
    final updated = [created, ...current];
    await _writeLocalCache(updated);
    await _firebaseSync.syncIncident(created);
    state = AsyncValue.data(updated);
  }

  Future<void> deleteIncident(String id) async {
    if (!id.startsWith('inc_')) {
      try {
        await _api.deleteIncident(id).timeout(const Duration(seconds: 3));
      } catch (_) {}
    }

    final current = await _readLocalCache();
    final updated = current.where((i) => i.id != id).toList();
    await _writeLocalCache(updated);
    state = AsyncValue.data(updated);
  }
}

final incidentsProvider =
    StateNotifierProvider<IncidentsNotifier, AsyncValue<List<Incident>>>((ref) {
  return IncidentsNotifier(ref.watch(incidentsApiProvider));
});
