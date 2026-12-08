import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/widgets/nirbhaya_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        context.go('/');
      }
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Emblem-matched Obsidian + Rose/Violet Radial Bloom
          AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) {
              final scale = 1.0 + (_glowController.value * 0.14);
              final opacity = 0.22 + (_glowController.value * 0.14);
              return Center(
                child: Container(
                  width: 340 * scale,
                  height: 340 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.brandRose.withValues(alpha: opacity),
                        AppColors.brandViolet.withValues(alpha: opacity * 0.6),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Central Brand Cluster
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NirbhayaEmblemFrame(size: 124, borderRadius: 32)
                    .animate()
                    .fadeIn(duration: 550.ms, curve: Curves.easeOut)
                    .scale(
                      begin: const Offset(0.75, 0.75),
                      end: const Offset(1.0, 1.0),
                      duration: 750.ms,
                      curve: Curves.easeOutBack,
                    )
                    .shimmer(
                      delay: 850.ms,
                      duration: 1100.ms,
                      color: AppColors.brandBlush.withValues(alpha: 0.25),
                    ),

                const SizedBox(height: AppSpacing.lg),

                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Colors.white, AppColors.brandBlush],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ).createShader(bounds),
                  child: const Text(
                    'NIRBHAYA',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4.5,
                      color: Colors.white,
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 300.ms, duration: 550.ms)
                    .slideY(begin: 0.3, end: 0, duration: 550.ms, curve: Curves.easeOutCubic),

                const SizedBox(height: 6),

                Text(
                  'FEARLESS  •  PROTECTED  •  EMPOWERED',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandBlush.withValues(alpha: 0.72),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 550.ms, duration: 500.ms)
                    .slideY(begin: 0.2, end: 0, duration: 450.ms),
              ],
            ),
          ),

          // Bottom Loading & Trust Pill
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Column(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.brandRose.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: AppColors.darkMutedForeground.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'End-to-End Encrypted Safety Network',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.4,
                        color: AppColors.darkMutedForeground.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ).animate().fadeIn(delay: 700.ms, duration: 500.ms),
          ),
        ],
      ),
    );
  }
}
