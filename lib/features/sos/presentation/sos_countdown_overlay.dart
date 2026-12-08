import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/features/sos/domain/sos_state.dart';
import 'package:nirbhaya/features/sos/providers/sos_provider.dart';

class SosCountdownOverlay extends ConsumerStatefulWidget {
  const SosCountdownOverlay({super.key});

  @override
  ConsumerState<SosCountdownOverlay> createState() => _SosCountdownOverlayState();
}

class _SosCountdownOverlayState extends ConsumerState<SosCountdownOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sosState = ref.watch(sosProvider);
    final isActivating = sosState.status == SosStatus.activating;
    final total = sosState.totalCountdownSeconds > 0 ? sosState.totalCountdownSeconds : 3;
    final progress = isActivating ? 0.0 : (sosState.countdownSeconds / total).clamp(0.0, 1.0);

    return Material(
      color: AppColors.darkBackground.withValues(alpha: 0.96),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Audio / Stealth Mode Status Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: sosState.isStealth
                      ? AppColors.brandViolet.withValues(alpha: 0.2)
                      : AppColors.emergencyRed.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: sosState.isStealth
                        ? AppColors.brandViolet.withValues(alpha: 0.55)
                        : AppColors.emergencyRed.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      sosState.isStealth ? Icons.visibility_off : Icons.volume_up,
                      size: 16,
                      color: sosState.isStealth
                          ? AppColors.brandBlush
                          : AppColors.emergencyRed,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sosState.isStealth
                          ? 'STEALTH DISPATCH ARMED (SILENT)'
                          : 'SIREN & STROBE ARMED',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Pulsing Countdown Ring
              ScaleTransition(
                scale: _scaleAnimation,
                child: SizedBox(
                  width: 196,
                  height: 196,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 196,
                        height: 196,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: AppColors.emergencyRed.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emergencyRed),
                        ),
                      ),
                      Container(
                        width: 164,
                        height: 164,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.emergencyRed.withValues(alpha: 0.42),
                              AppColors.darkCard.withValues(alpha: 0.92),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.emergencyRed.withValues(alpha: 0.55),
                              blurRadius: 36,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Center(
                          child: isActivating
                              ? const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 34,
                                      height: 34,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'ACTIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  '${sosState.countdownSeconds}',
                                  style: const TextStyle(
                                    fontSize: 82,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1.0,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Text(
                isActivating ? 'ENGAGING EMERGENCY PROTOCOL' : 'BROADCASTING DISTRESS',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.emergencyRed,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ).animate().fadeIn(duration: 250.ms),

              const SizedBox(height: 10),

              const Text(
                'Siren alarm, live GPS broadcast & trusted guardian alerts trigger automatically when countdown completes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkMutedForeground,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),

              const Spacer(),

              // Instant Override Button
              if (!isActivating)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ref.read(sosProvider.notifier).activateImmediately();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emergencyRed,
                      foregroundColor: Colors.white,
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.campaign, size: 22),
                    label: const Text(
                      'SEND SOS NOW',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              // Direct Cancel Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ref.read(sosProvider.notifier).cancelSos();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkForeground,
                    foregroundColor: AppColors.darkBackground,
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.close, size: 24),
                  label: const Text(
                    'CANCEL SOS',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
