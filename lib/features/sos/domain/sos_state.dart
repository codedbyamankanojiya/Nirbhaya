enum SosStatus { idle, countdown, activating, active, resolving, resolved, cancelled, failed }

class SosState {
  final SosStatus status;
  final int countdownSeconds;
  final int totalCountdownSeconds;
  final String? sosId;
  final String? errorMessage;
  final double? latitude;
  final double? longitude;
  final bool isSirenActive;
  final bool isTorchActive;
  final bool isStealth;

  SosState({
    this.status = SosStatus.idle,
    this.countdownSeconds = 0,
    this.totalCountdownSeconds = 3,
    this.sosId,
    this.errorMessage,
    this.latitude,
    this.longitude,
    this.isSirenActive = false,
    this.isTorchActive = false,
    this.isStealth = false,
  });

  SosState copyWith({
    SosStatus? status,
    int? countdownSeconds,
    int? totalCountdownSeconds,
    String? sosId,
    String? errorMessage,
    double? latitude,
    double? longitude,
    bool? isSirenActive,
    bool? isTorchActive,
    bool? isStealth,
  }) {
    return SosState(
      status: status ?? this.status,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      totalCountdownSeconds: totalCountdownSeconds ?? this.totalCountdownSeconds,
      sosId: sosId ?? this.sosId,
      errorMessage: errorMessage ?? this.errorMessage,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isSirenActive: isSirenActive ?? this.isSirenActive,
      isTorchActive: isTorchActive ?? this.isTorchActive,
      isStealth: isStealth ?? this.isStealth,
    );
  }
}
