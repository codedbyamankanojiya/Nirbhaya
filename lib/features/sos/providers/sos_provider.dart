import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:nirbhaya/core/services/emergency_audio_service.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/location/providers/location_provider.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';
import 'package:nirbhaya/features/sos/data/sos_api.dart';
import 'package:nirbhaya/features/sos/data/sos_repository.dart';
import '../domain/sos_state.dart';

final sosApiProvider = Provider<SosApi>((ref) => SosApi(ref.watch(apiClientProvider)));

final sosRepositoryProvider = Provider<SosRepository>((ref) {
  return SosRepository(
    ref.watch(sosApiProvider),
    ref.watch(locationServiceProvider),
  );
});

final sosProvider = StateNotifierProvider<SosNotifier, SosState>((ref) {
  return SosNotifier(ref, ref.watch(sosRepositoryProvider));
});

class SosNotifier extends StateNotifier<SosState> {
  final Ref _ref;
  final SosRepository _sosRepository;
  final EmergencyAudioService _audioService = EmergencyAudioService.instance;

  Timer? _countdownTimer;
  int _activationEpoch = 0;

  SosNotifier(this._ref, this._sosRepository) : super(SosState());

  void triggerSos({int? countdownDuration}) {
    // Prevent duplicate re-trigger while already active
    if (state.status == SosStatus.active || state.status == SosStatus.activating) {
      return;
    }

    _cancelTimer();
    final epoch = ++_activationEpoch;
    final settings = _ref.read(safetySettingsProvider);
    final duration = (countdownDuration ?? settings.sosCountdownSeconds).clamp(1, 15);
    final stealth = settings.stealthMode;

    if (duration <= 0) {
      _activateSos(epoch, stealth: stealth);
      return;
    }

    state = SosState(
      status: SosStatus.countdown,
      countdownSeconds: duration,
      totalCountdownSeconds: duration,
      isStealth: stealth,
    );

    // Audible & haptic cue for initial tick
    _emitCountdownCue(stealth: stealth, hapticEnabled: settings.hapticFeedback);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (epoch != _activationEpoch || state.status != SosStatus.countdown) {
        timer.cancel();
        return;
      }

      final nextRemaining = state.countdownSeconds - 1;
      if (nextRemaining >= 1) {
        state = state.copyWith(countdownSeconds: nextRemaining);
        _emitCountdownCue(stealth: stealth, hapticEnabled: settings.hapticFeedback);
      } else {
        timer.cancel();
        _countdownTimer = null;
        _activateSos(epoch, stealth: stealth);
      }
    });
  }

  void _emitCountdownCue({required bool stealth, required bool hapticEnabled}) {
    if (!stealth) {
      _audioService.playCountdownBeep();
    }
    if (hapticEnabled) {
      try {
        HapticFeedback.heavyImpact();
      } catch (_) {}
    }
  }

  /// Skips remaining countdown seconds and activates SOS immediately.
  void activateImmediately() {
    if (state.status != SosStatus.countdown) return;
    _cancelTimer();
    final stealth = state.isStealth;
    _activateSos(_activationEpoch, stealth: stealth);
  }

  void _cancelTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  Future<void> _stopAllHardwareAlerts() async {
    await _audioService.stopSiren();
    await _audioService.stopTorchStrobe();
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    try {
      await Vibration.cancel();
    } catch (_) {}
  }

  Future<void> cancelSos() async {
    _activationEpoch++;
    _cancelTimer();

    final activeSosId = state.sosId;

    // Reset state synchronously so overlays dismiss without delay
    state = SosState(status: SosStatus.idle);

    await _stopAllHardwareAlerts();

    if (activeSosId != null) {
      try {
        await _sosRepository.cancelSos(activeSosId);
      } catch (_) {}
    }
  }

  Future<void> _activateSos(int epoch, {required bool stealth}) async {
    if (epoch != _activationEpoch) return;

    final settings = _ref.read(safetySettingsProvider);
    final immediateId = 'local_sos_${DateTime.now().millisecondsSinceEpoch}';

    // Transition straight to active immediately (never hang at "1")
    state = state.copyWith(
      status: SosStatus.activating,
      countdownSeconds: 0,
      isStealth: stealth,
    );

    // Engage device hardware immediately (wakelock + loud siren + strobe + vibration)
    try {
      await WakelockPlus.enable();
    } catch (_) {}

    bool sirenStarted = false;
    bool torchStarted = false;
    if (!stealth) {
      await _audioService.startSiren();
      sirenStarted = true;
      await _audioService.startTorchStrobe();
      torchStarted = true;
    }

    if (settings.hapticFeedback && !stealth) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(pattern: [0, 500, 350, 500], repeat: 0);
        }
      } catch (_) {}
    }

    if (epoch != _activationEpoch) {
      await _stopAllHardwareAlerts();
      return;
    }

    // Grab last known GPS instantaneously (<400ms) so UI navigates to SosActiveScreen right away
    final fastLoc = await _sosRepository.getFastLocation();
    if (epoch != _activationEpoch) {
      await _stopAllHardwareAlerts();
      return;
    }

    state = state.copyWith(
      status: SosStatus.active,
      countdownSeconds: 0,
      sosId: immediateId,
      latitude: fastLoc.lat,
      longitude: fastLoc.lng,
      isSirenActive: sirenStarted,
      isTorchActive: torchStarted,
      errorMessage: null,
    );

    // Dispatch cloud alert & acquire refined high-accuracy GPS asynchronously in background
    unawaited(_dispatchAndRefineLocation(epoch, fastLoc.lat, fastLoc.lng));
  }

  Future<void> _dispatchAndRefineLocation(int epoch, double? fastLat, double? fastLng) async {
    try {
      final result = await _sosRepository.triggerSos(
        initialLat: fastLat,
        initialLng: fastLng,
      );
      if (epoch != _activationEpoch || state.status != SosStatus.active) return;

      final effectiveSosId = result.sosId ?? state.sosId;
      state = state.copyWith(
        sosId: effectiveSosId,
        latitude: result.latitude ?? state.latitude,
        longitude: result.longitude ?? state.longitude,
        errorMessage: result.success ? null : 'Offline emergency dispatch active',
      );

      // Refine GPS coordinates dynamically if initial cached fix was null/stale
      final preciseLoc = await _sosRepository.getPreciseLocation();
      if (epoch != _activationEpoch || state.status != SosStatus.active) return;

      if (preciseLoc.lat != null && preciseLoc.lng != null) {
        state = state.copyWith(
          latitude: preciseLoc.lat,
          longitude: preciseLoc.lng,
        );
        if (effectiveSosId != null) {
          await _sosRepository.updateSosLocation(
            effectiveSosId,
            preciseLoc.lat!,
            preciseLoc.lng!,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> toggleSiren() async {
    if (state.status != SosStatus.active) return;
    if (state.isSirenActive) {
      await _audioService.stopSiren();
      state = state.copyWith(isSirenActive: false);
    } else {
      await _audioService.startSiren();
      state = state.copyWith(isSirenActive: true);
    }
  }

  Future<void> toggleTorch() async {
    if (state.status != SosStatus.active) return;
    if (state.isTorchActive) {
      await _audioService.stopTorchStrobe();
      state = state.copyWith(isTorchActive: false);
    } else {
      await _audioService.startTorchStrobe();
      state = state.copyWith(isTorchActive: true);
    }
  }

  Future<void> resolveSos() async {
    _activationEpoch++;
    _cancelTimer();

    final activeSosId = state.sosId;
    state = state.copyWith(
      status: SosStatus.resolved,
      isSirenActive: false,
      isTorchActive: false,
    );

    await _stopAllHardwareAlerts();

    if (activeSosId != null) {
      try {
        await _sosRepository.resolveSos(activeSosId);
      } catch (_) {}
    }

    state = SosState(status: SosStatus.idle);
  }

  void resetToIdle() {
    _activationEpoch++;
    _cancelTimer();
    _stopAllHardwareAlerts();
    state = SosState(status: SosStatus.idle);
  }

  @override
  void dispose() {
    _activationEpoch++;
    _cancelTimer();
    _stopAllHardwareAlerts();
    super.dispose();
  }
}
