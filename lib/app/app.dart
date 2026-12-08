import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/app/router.dart';
import 'package:nirbhaya/core/services/emergency_audio_service.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';
import 'package:nirbhaya/features/settings/providers/theme_provider.dart';
import 'package:nirbhaya/features/sos/domain/sos_state.dart';
import 'package:nirbhaya/features/sos/presentation/sos_countdown_overlay.dart';
import 'package:nirbhaya/features/sos/providers/sos_provider.dart';

class NirbhayaApp extends ConsumerStatefulWidget {
  const NirbhayaApp({super.key});

  @override
  ConsumerState<NirbhayaApp> createState() => _NirbhayaAppState();
}

class _NirbhayaAppState extends ConsumerState<NirbhayaApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authProvider.notifier).tryAutoLogin();
      EmergencyAudioService.instance.setOnHardwareSosTrigger((_) {
        final currentStatus = ref.read(sosProvider).status;
        if (currentStatus == SosStatus.idle) {
          ref.read(sosProvider.notifier).triggerSos();
        }
      });
    });
  }

  @override
  void dispose() {
    EmergencyAudioService.instance.setOnHardwareSosTrigger(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final safetySettings = ref.watch(safetySettingsProvider);
    final sosState = ref.watch(sosProvider);

    // Global SOS navigation listener works from EVERY tab/screen (including hardware shake/volume triggers)
    ref.listen<SosState>(sosProvider, (prev, next) {
      if (prev?.status != SosStatus.active && next.status == SosStatus.active) {
        goRouter.push('/sos-active');
      }
    });

    return MaterialApp.router(
      title: 'Nirbhaya',
      theme: AppTheme.buildLightTheme(highContrast: safetySettings.highContrast),
      darkTheme: AppTheme.buildDarkTheme(highContrast: safetySettings.highContrast),
      themeMode: themeMode,
      routerConfig: goRouter,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final currentScale = MediaQuery.textScalerOf(context).scale(1.0);
        final effectiveScale = (currentScale * safetySettings.fontScale).clamp(0.85, 1.45);
        final showCountdownOverlay =
            sosState.status == SosStatus.countdown || sosState.status == SosStatus.activating;

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(effectiveScale),
          ),
          child: Stack(
            children: [
              child,
              if (showCountdownOverlay) const SosCountdownOverlay(),
            ],
          ),
        );
      },
    );
  }
}
