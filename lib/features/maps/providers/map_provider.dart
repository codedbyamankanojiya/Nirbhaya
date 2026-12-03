import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:nirbhaya/features/location/data/location_service.dart';
import 'package:nirbhaya/features/location/providers/location_provider.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';

class NearbyPlace {
  final String name;
  final String type;
  final LatLng position;
  final String? phone;

  const NearbyPlace({
    required this.name,
    required this.type,
    required this.position,
    this.phone,
  });
}

class MapState {
  final LatLng? userPosition;
  final List<NearbyPlace> nearbyPlaces;
  final bool isLoading;
  final String? error;
  final double zoomLevel;
  final bool isLiveTracking;
  final bool followUser;
  final double? heading;
  final double? accuracy;

  const MapState({
    this.userPosition,
    this.nearbyPlaces = const [],
    this.isLoading = true,
    this.error,
    this.zoomLevel = 15.0,
    this.isLiveTracking = false,
    this.followUser = true,
    this.heading,
    this.accuracy,
  });

  MapState copyWith({
    LatLng? userPosition,
    List<NearbyPlace>? nearbyPlaces,
    bool? isLoading,
    String? error,
    double? zoomLevel,
    bool? isLiveTracking,
    bool? followUser,
    double? heading,
    double? accuracy,
  }) {
    return MapState(
      userPosition: userPosition ?? this.userPosition,
      nearbyPlaces: nearbyPlaces ?? this.nearbyPlaces,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      isLiveTracking: isLiveTracking ?? this.isLiveTracking,
      followUser: followUser ?? this.followUser,
      heading: heading ?? this.heading,
      accuracy: accuracy ?? this.accuracy,
    );
  }
}

class MapNotifier extends StateNotifier<MapState> {
  final Ref _ref;
  StreamSubscription<Position>? _positionSubscription;
  LatLng? _lastLoadedPlacesCenter;

  MapNotifier(this._ref) : super(const MapState()) {
    _initializeMap();
  }

  int _distanceFilterForMode(String accuracyMode) {
    switch (accuracyMode) {
      case 'battery_saver':
        return 100;
      case 'balanced':
        return 25;
      case 'high':
      default:
        return 3;
    }
  }

  Future<void> _initializeMap() async {
    state = state.copyWith(isLoading: true);
    try {
      final locationService = _ref.read(locationServiceProvider);
      final permission = await locationService.checkAndRequestPermission();

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLoading: false,
          error: 'Location permission denied. Enable it in settings.',
          userPosition: const LatLng(28.6139, 77.2090),
        );
        _loadNearbyPlaces(const LatLng(28.6139, 77.2090));
        return;
      }

      // Show last known coordinate instantaneously if available, then live position
      final lastKnown = await locationService.getLastKnownPosition();
      if (lastKnown != null) {
        final fastLatLng = LatLng(lastKnown.latitude, lastKnown.longitude);
        state = state.copyWith(
          userPosition: fastLatLng,
          isLoading: false,
          heading: lastKnown.heading,
          accuracy: lastKnown.accuracy,
        );
      }

      final initialPosition = await locationService
          .getCurrentPosition()
          .timeout(const Duration(seconds: 6), onTimeout: () => lastKnown);
      final latLng = initialPosition != null
          ? LatLng(initialPosition.latitude, initialPosition.longitude)
          : const LatLng(28.6139, 77.2090);

      state = state.copyWith(
        userPosition: latLng,
        isLoading: false,
        heading: initialPosition?.heading,
        accuracy: initialPosition?.accuracy,
      );

      _loadNearbyPlaces(latLng);
      _startLiveTracking(locationService);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to acquire location. Showing default safety area.',
        userPosition: const LatLng(28.6139, 77.2090),
      );
      _loadNearbyPlaces(const LatLng(28.6139, 77.2090));
    }
  }

  void _startLiveTracking(LocationService locationService) {
    _positionSubscription?.cancel();
    final accuracyMode = _ref.read(safetySettingsProvider).locationAccuracy;
    final filterMeters = _distanceFilterForMode(accuracyMode);

    _positionSubscription = locationService
        .getPositionStream(distanceFilter: filterMeters)
        .listen(
      (Position position) {
        final newLatLng = LatLng(position.latitude, position.longitude);

        state = state.copyWith(
          userPosition: newLatLng,
          isLiveTracking: true,
          heading: position.heading,
          accuracy: position.accuracy,
          error: null,
        );

        if (_lastLoadedPlacesCenter == null) {
          _loadNearbyPlaces(newLatLng);
        } else {
          final distance = const Distance().as(
            LengthUnit.Meter,
            _lastLoadedPlacesCenter!,
            newLatLng,
          );
          if (distance > 250) {
            _loadNearbyPlaces(newLatLng);
          }
        }
      },
      onError: (_) {
        state = state.copyWith(isLiveTracking: false);
      },
    );
  }

  Future<void> _loadNearbyPlaces(LatLng center) async {
    _lastLoadedPlacesCenter = center;
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );

      final policeResponse = await dio.get(
        'https://photon.komoot.io/api/',
        queryParameters: {
          'q': 'police',
          'lat': center.latitude,
          'lon': center.longitude,
          'limit': 5,
        },
      );

      final hospitalResponse = await dio.get(
        'https://photon.komoot.io/api/',
        queryParameters: {
          'q': 'hospital',
          'lat': center.latitude,
          'lon': center.longitude,
          'limit': 5,
        },
      );

      final List<NearbyPlace> realPlaces = [];

      void parseFeatures(dynamic data, String type, String defaultName, String phone) {
        if (data != null && data['features'] is List) {
          for (final f in (data['features'] as List)) {
            final props = f['properties'] as Map<String, dynamic>?;
            final geom = f['geometry'] as Map<String, dynamic>?;
            final coords = geom?['coordinates'] as List?;
            if (coords != null && coords.length >= 2) {
              final lon = (coords[0] as num).toDouble();
              final lat = (coords[1] as num).toDouble();
              final name = props?['name'] as String? ?? defaultName;
              realPlaces.add(
                NearbyPlace(
                  name: name,
                  type: type,
                  position: LatLng(lat, lon),
                  phone: phone,
                ),
              );
            }
          }
        }
      }

      parseFeatures(policeResponse.data, 'police', 'Police Station', '100');
      parseFeatures(hospitalResponse.data, 'hospital', 'Hospital & Trauma Center', '102');

      if (realPlaces.isNotEmpty) {
        state = state.copyWith(nearbyPlaces: realPlaces);
        return;
      }
    } catch (_) {
      // Offline fallback: safety checkpoints around current coordinates
    }

    final fallbackPlaces = [
      NearbyPlace(
        name: 'Emergency Police Station',
        type: 'police',
        position: LatLng(center.latitude + 0.0035, center.longitude + 0.0028),
        phone: '100',
      ),
      NearbyPlace(
        name: 'Trauma & Emergency Hospital',
        type: 'hospital',
        position: LatLng(center.latitude - 0.0025, center.longitude + 0.0042),
        phone: '102',
      ),
      NearbyPlace(
        name: 'Women One-Stop Crisis Center',
        type: 'shelter',
        position: LatLng(center.latitude + 0.0055, center.longitude - 0.0035),
        phone: '181',
      ),
      NearbyPlace(
        name: 'Fire & Rescue Station',
        type: 'fire',
        position: LatLng(center.latitude - 0.0045, center.longitude - 0.0038),
        phone: '101',
      ),
    ];

    state = state.copyWith(nearbyPlaces: fallbackPlaces);
  }

  void toggleFollowUser() {
    state = state.copyWith(followUser: !state.followUser);
  }

  void setFollowUser(bool follow) {
    state = state.copyWith(followUser: follow);
  }

  void refreshLocation() {
    _initializeMap();
  }

  void updateZoom(double zoom) {
    state = state.copyWith(zoomLevel: zoom);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }
}

final mapProvider = StateNotifierProvider<MapNotifier, MapState>((ref) {
  // Automatically re-bind GPS distance filter when user changes location accuracy in Settings
  ref.watch(safetySettingsProvider.select((s) => s.locationAccuracy));
  return MapNotifier(ref);
});
