import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controls native hardware safety mechanisms: loud SOS alarm siren, countdown
/// alert beeps, fake-call ringtone, SOS flashlight strobe, and covert audio capture.
class EmergencyAudioService {
  EmergencyAudioService._();

  static final EmergencyAudioService instance = EmergencyAudioService._();

  static const MethodChannel _channel =
      MethodChannel('com.nirbhaya.nirbhaya/emergency_hardware');

  bool _isSirenPlaying = false;
  bool _isTorchActive = false;

  bool get isSirenPlaying => _isSirenPlaying;
  bool get isTorchActive => _isTorchActive;

  Future<void> playCountdownBeep() async {
    try {
      await _channel.invokeMethod('playCountdownBeep');
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  Future<void> startSiren() async {
    if (_isSirenPlaying) return;
    _isSirenPlaying = true;
    try {
      await _channel.invokeMethod('startSiren');
    } catch (e) {
      debugPrint('EmergencyAudioService startSiren fallback: $e');
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  Future<void> stopSiren() async {
    _isSirenPlaying = false;
    try {
      await _channel.invokeMethod('stopSiren');
    } catch (e) {
      debugPrint('EmergencyAudioService stopSiren fallback: $e');
    }
  }

  Future<void> startRingtone() async {
    try {
      await _channel.invokeMethod('startRingtone');
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  Future<void> stopRingtone() async {
    try {
      await _channel.invokeMethod('stopRingtone');
    } catch (_) {}
  }

  Future<void> startTorchStrobe() async {
    if (_isTorchActive) return;
    _isTorchActive = true;
    try {
      await _channel.invokeMethod('startTorchStrobe');
    } catch (_) {
      _isTorchActive = false;
    }
  }

  Future<void> stopTorchStrobe() async {
    _isTorchActive = false;
    try {
      await _channel.invokeMethod('stopTorchStrobe');
    } catch (_) {}
  }

  Future<String?> startAudioRecord() async {
    try {
      final path = await _channel.invokeMethod<String>('startAudioRecord');
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<String?> stopAudioRecord() async {
    try {
      final path = await _channel.invokeMethod<String>('stopAudioRecord');
      return path;
    } catch (_) {
      return null;
    }
  }
}
