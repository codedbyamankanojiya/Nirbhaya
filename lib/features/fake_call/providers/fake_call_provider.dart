import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import 'package:nirbhaya/core/services/emergency_audio_service.dart';

class FakeCallState {
  final String callerName;
  final String callerRelation;
  final int delaySeconds;
  final bool isRinging;
  final bool isInCall;
  final int callDuration;

  FakeCallState({
    this.callerName = 'Mom',
    this.callerRelation = 'Family',
    this.delaySeconds = 0,
    this.isRinging = false,
    this.isInCall = false,
    this.callDuration = 0,
  });

  FakeCallState copyWith({
    String? callerName,
    String? callerRelation,
    int? delaySeconds,
    bool? isRinging,
    bool? isInCall,
    int? callDuration,
  }) {
    return FakeCallState(
      callerName: callerName ?? this.callerName,
      callerRelation: callerRelation ?? this.callerRelation,
      delaySeconds: delaySeconds ?? this.delaySeconds,
      isRinging: isRinging ?? this.isRinging,
      isInCall: isInCall ?? this.isInCall,
      callDuration: callDuration ?? this.callDuration,
    );
  }
}

class FakeCallNotifier extends StateNotifier<FakeCallState> {
  FakeCallNotifier() : super(FakeCallState());

  Timer? _delayTimer;
  Timer? _callTimer;
  Timer? _vibrationTimer;

  void setCallerInfo(String name, String relation) {
    final safeName = name.trim().isEmpty ? 'Mom' : name.trim();
    state = state.copyWith(callerName: safeName, callerRelation: relation);
  }

  void startFakeCall(int delaySeconds) {
    _cleanup();
    state = state.copyWith(
      delaySeconds: delaySeconds,
      isRinging: false,
      isInCall: false,
      callDuration: 0,
    );

    if (delaySeconds <= 0) {
      _beginRinging();
      return;
    }

    _delayTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = state.delaySeconds - 1;
      if (remaining > 0) {
        state = state.copyWith(delaySeconds: remaining);
      } else {
        timer.cancel();
        _delayTimer = null;
        _beginRinging();
      }
    });
  }

  void _beginRinging() {
    state = state.copyWith(delaySeconds: 0, isRinging: true);
    EmergencyAudioService.instance.startRingtone();
    _startVibration();
  }

  void _startVibration() {
    _vibrationTimer?.cancel();
    try {
      Vibration.vibrate(pattern: [0, 800, 700, 800], repeat: 0);
    } catch (_) {}
    _vibrationTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (state.isRinging) {
        HapticFeedback.vibrate();
      } else {
        timer.cancel();
      }
    });
  }

  void _stopRingingHardware() {
    EmergencyAudioService.instance.stopRingtone();
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    try {
      Vibration.cancel();
    } catch (_) {}
  }

  void acceptCall() {
    _stopRingingHardware();
    state = state.copyWith(isRinging: false, isInCall: true);

    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      state = state.copyWith(callDuration: state.callDuration + 1);
    });
  }

  void endCall() {
    _cleanup();
    state = FakeCallState();
  }

  void declineCall() {
    endCall();
  }

  void _cleanup() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _callTimer?.cancel();
    _callTimer = null;
    _stopRingingHardware();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}

final fakeCallProvider = StateNotifierProvider<FakeCallNotifier, FakeCallState>((ref) {
  return FakeCallNotifier();
});
