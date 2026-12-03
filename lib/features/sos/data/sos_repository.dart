import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/features/sos/data/sos_api.dart';
import 'package:nirbhaya/features/location/data/location_service.dart';
import 'package:nirbhaya/core/services/firebase_sync_service.dart';
import 'package:nirbhaya/shared/models/api_response.dart';

class SosTriggerResult {
  final bool success;
  final String? sosId;
  final double? latitude;
  final double? longitude;
  final String message;

  SosTriggerResult({
    required this.success,
    this.sosId,
    this.latitude,
    this.longitude,
    required this.message,
  });
}

class SosRepository {
  final SosApi _sosApi;
  final LocationService _locationService;
  final FirebaseSyncService _firebaseSyncService = FirebaseSyncService();
  static const String _cachedProfileKey = 'cached_profile';
  static const String sosCountKey = 'local_sos_count';

  SosRepository(this._sosApi, this._locationService);

  Future<ProfileModel?> _getCachedProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_cachedProfileKey);
      if (data != null) {
        return ProfileModel.fromJson(jsonDecode(data) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _incrementLocalSosCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(sosCountKey) ?? 0;
      await prefs.setInt(sosCountKey, current + 1);
    } catch (_) {}
  }

  Future<String> _buildDistressDescription([String? description]) async {
    String effectiveDescription = description ?? 'EMERGENCY DISTRESS DISPATCH';
    final profile = await _getCachedProfile();
    if (profile != null) {
      final details = <String>[];
      if (profile.name.isNotEmpty) details.add('Victim: ${profile.name}');
      if (profile.bloodGroup != null && profile.bloodGroup != 'Not set') {
        details.add('Blood: ${profile.bloodGroup}');
      }
      if (profile.allergies != null) details.add('Allergies: ${profile.allergies}');
      if (profile.conditions != null) details.add('Conditions: ${profile.conditions}');
      if (profile.emergencyPhone != null && profile.emergencyPhone != 'Not set') {
        details.add('Emergency Contact: ${profile.emergencyPhone}');
      }
      if (profile.vehicleNumber != null) details.add('Vehicle: ${profile.vehicleNumber}');

      if (details.isNotEmpty) {
        effectiveDescription = '$effectiveDescription | [${details.join('; ')}]';
      }
    }
    return effectiveDescription;
  }

  /// Fast-path cached coordinates so SOS never blocks waiting for cold GPS.
  Future<({double? lat, double? lng})> getFastLocation() async {
    try {
      final lastKnown = await _locationService
          .getLastKnownPosition()
          .timeout(const Duration(milliseconds: 400));
      if (lastKnown != null) {
        return (lat: lastKnown.latitude, lng: lastKnown.longitude);
      }
    } catch (_) {}
    return (lat: null, lng: null);
  }

  /// Refined GPS acquisition with bounded timeout so it never hangs.
  Future<({double? lat, double? lng})> getPreciseLocation() async {
    try {
      final position = await _locationService
          .getCurrentPosition()
          .timeout(const Duration(seconds: 4));
      if (position != null) {
        return (lat: position.latitude, lng: position.longitude);
      }
    } catch (_) {}
    return await getFastLocation();
  }

  Future<SosTriggerResult> triggerSos({
    double? initialLat,
    double? initialLng,
    String? description,
  }) async {
    double? latitude = initialLat;
    double? longitude = initialLng;

    if (latitude == null || longitude == null) {
      final fastLoc = await getFastLocation();
      latitude = fastLoc.lat;
      longitude = fastLoc.lng;
    }

    await _incrementLocalSosCount();
    final effectiveDescription = await _buildDistressDescription(description);

    // Non-blocking Cloud Firestore dispatch (returns client ID immediately)
    final firestoreSosId = await _firebaseSyncService.recordSosAlert(
      latitude: latitude,
      longitude: longitude,
      description: effectiveDescription,
    );

    final fallbackId = firestoreSosId ?? 'local_sos_${DateTime.now().millisecondsSinceEpoch}';

    // Background REST API sync with short timeout so it never stalls UI
    try {
      final response = await _sosApi
          .triggerSos(
            latitude: latitude,
            longitude: longitude,
            description: effectiveDescription,
          )
          .timeout(const Duration(seconds: 3));

      if (response.success && response.data != null) {
        return SosTriggerResult(
          success: true,
          sosId: response.data['id']?.toString() ?? fallbackId,
          latitude: latitude,
          longitude: longitude,
          message: response.message,
        );
      }
    } catch (_) {
      // Expected in standalone / Firebase-first mode
    }

    return SosTriggerResult(
      success: firestoreSosId != null,
      sosId: fallbackId,
      latitude: latitude,
      longitude: longitude,
      message: firestoreSosId != null ? 'Dispatched via Cloud Firestore' : 'Local emergency mode active',
    );
  }

  Future<void> updateSosLocation(String sosId, double lat, double lng) async {
    await _firebaseSyncService.updateSosLocation(sosId, lat, lng);
  }

  Future<ApiResponse<dynamic>> getSosHistory({int page = 1, int limit = 10}) async {
    return _sosApi.getSosHistory(page: page, limit: limit);
  }

  Future<ApiResponse<dynamic>> cancelSos(String id) async {
    await _firebaseSyncService.updateSosStatus(id, 'FALSE_ALARM');
    if (id.startsWith('local_')) {
      return ApiResponse(success: true, message: 'Local SOS cancelled', data: null);
    }
    try {
      return await _sosApi.updateSosStatus(id, 'FALSE_ALARM').timeout(const Duration(seconds: 2));
    } catch (_) {
      return ApiResponse(success: true, message: 'SOS cancelled', data: null);
    }
  }

  Future<ApiResponse<dynamic>> resolveSos(String id) async {
    await _firebaseSyncService.updateSosStatus(id, 'RESOLVED');
    if (id.startsWith('local_')) {
      return ApiResponse(success: true, message: 'Local SOS resolved', data: null);
    }
    try {
      return await _sosApi.updateSosStatus(id, 'RESOLVED').timeout(const Duration(seconds: 2));
    } catch (_) {
      return ApiResponse(success: true, message: 'SOS resolved', data: null);
    }
  }
}
