import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Brand Safety Colors
  static const brandCrimson = Color(0xFFE11D48);
  static const brandRoseSoft = Color(0xFFFDA4AF);
  static const brandAmber = Color(0xFFF59E0B);
  static const brandEmerald = Color(0xFF10B981);

  // Dark Theme Colors
  static const darkBackground = Color(0xFF09080F);
  static const darkForeground = Color(0xFFFAFAFA);
  static const darkCard = Color(0xFF14131E);
  static const darkCardElevated = Color(0xFF1C1B29);
  static const darkPrimary = Color(0xFFE11D48);
  static const darkPrimaryForeground = Color(0xFFFFFFFF);
  static const darkSecondary = Color(0xFF27272A);
  static const darkMuted = Color(0xFF27272A);
  static const darkMutedForeground = Color(0xFFA1A1AA);
  static const darkAccent = Color(0xFFFDA4AF);
  static const darkDestructive = Color(0xFFDC2626);
  static const darkBorder = Color(0xFF272636);
  static const darkRing = Color(0xFFE11D48);

  // Light Theme Colors
  static const lightBackground = Color(0xFFF8F7FC);
  static const lightForeground = Color(0xFF09080F);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightPrimary = Color(0xFFE11D48);
  static const lightAccent = Color(0xFFFCE7F3);
  static const lightDestructive = Color(0xFFDC2626);
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
}

class AppRadius {
  static const double base = 16.0;
  static const BorderRadius baseRadius = BorderRadius.all(Radius.circular(base));
}

class AppTheme {
  static ThemeData get darkTheme => buildDarkTheme();
  static ThemeData get lightTheme => buildLightTheme();

  static ThemeData buildDarkTheme({bool highContrast = false}) {
    final baseTextTheme = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final bgColor = highContrast ? Colors.black : AppColors.darkBackground;
    final cardColor = highContrast ? const Color(0xFF0D0D12) : AppColors.darkCard;
    final borderColor = highContrast ? Colors.white54 : Colors.white.withValues(alpha: 0.1);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgColor,
      colorScheme: ColorScheme.dark(
        surface: bgColor,
        surfaceContainerHighest: AppColors.darkCardElevated,
        primary: AppColors.darkPrimary,
        onPrimary: Colors.white,
        secondary: AppColors.brandAmber,
        onSecondary: Colors.black,
        error: AppColors.darkDestructive,
        onSurface: Colors.white,
        onSurfaceVariant: highContrast ? Colors.white70 : Colors.white60,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.baseRadius,
          side: BorderSide(color: borderColor, width: highContrast ? 1.5 : 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.brandCrimson, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: AppColors.brandCrimson.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            );
          }
          return const TextStyle(color: Colors.white60, fontSize: 11);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.brandRoseSoft, size: 22);
          }
          return const IconThemeData(color: Colors.white60, size: 22);
        }),
      ),
    );
  }

  static ThemeData buildLightTheme({bool highContrast = false}) {
    final baseTextTheme = GoogleFonts.interTextTheme(ThemeData.light().textTheme);
    final bgColor = highContrast ? Colors.white : AppColors.lightBackground;
    final cardColor = AppColors.lightCard;
    final borderColor = highContrast ? Colors.black54 : Colors.black.withValues(alpha: 0.08);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgColor,
      colorScheme: ColorScheme.light(
        surface: bgColor,
        surfaceContainerHighest: const Color(0xFFEEEAF7),
        primary: AppColors.lightPrimary,
        onPrimary: Colors.white,
        secondary: AppColors.lightAccent,
        onSecondary: AppColors.lightForeground,
        error: AppColors.lightDestructive,
        onSurface: AppColors.lightForeground,
        onSurfaceVariant: highContrast ? Colors.black87 : const Color(0xFF52525B),
      ),
      textTheme: baseTextTheme,
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.baseRadius,
          side: BorderSide(color: borderColor, width: highContrast ? 1.5 : 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightPrimary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.lightPrimary.withValues(alpha: 0.14),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.lightPrimary, size: 22);
          }
          return const IconThemeData(color: Color(0xFF52525B), size: 22);
        }),
      ),
    );
  }
}
