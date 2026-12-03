import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/app/router.dart';
import 'package:nirbhaya/features/settings/providers/settings_provider.dart';
import 'package:nirbhaya/features/settings/providers/theme_provider.dart';
import 'package:nirbhaya/features/auth/providers/auth_providers.dart';

class NirbhayaApp extends ConsumerStatefulWidget {
  const NirbhayaApp({super.key});

  @override
  ConsumerState<NirbhayaApp> createState() => _NirbhayaAppState();
}

class _NirbhayaAppState extends ConsumerState<NirbhayaApp> {
  @override
  void initState() {
    super.initState();
    // Attempt session restoration in background
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authProvider.notifier).tryAutoLogin();
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final safetySettings = ref.watch(safetySettingsProvider);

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
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(effectiveScale),
          ),
          child: child,
        );
      },
    );
  }
}
