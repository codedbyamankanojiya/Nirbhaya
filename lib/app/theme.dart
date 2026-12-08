import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Primary Signature Palette (Derived directly from Nirbhaya-Emblem.png)
  static const brandRose = Color(0xFFEC4899);
  static const brandCrimson = Color(0xFFE11D62);
  static const brandViolet = Color(0xFF9333EA);
  static const brandBlush = Color(0xFFFBCFE8);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandRose, brandViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Dark Theme Surfaces (Obsidian Plum)
  static const darkBackground = Color(0xFF0A0710);
  static const darkCard = Color(0xFF120E1B);
  static const darkCardElevated = Color(0xFF1B1528);
  static const darkBorder = Color(0xFF282038);
  static const darkForeground = Color(0xFFF8F6FA);
  static const darkMutedForeground = Color(0xFFA297B2);

  // Light Theme Surfaces (Clean Editorial Ivory-Plum)
  static const lightBackground = Color(0xFFFAF8FC);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightCardElevated = Color(0xFFF3EEF8);
  static const lightBorder = Color(0xFFE6DDF0);
  static const lightForeground = Color(0xFF150F1E);
  static const lightMutedForeground = Color(0xFF6B5F7D);

  // Strictly Functional Status Semantics (Never decorative)
  static const emergencyRed = Color(0xFFEF4444);
  static const safeGreen = Color(0xFF10B981);
  static const warningAmber = Color(0xFFF59E0B);

  // Aliases kept clean for any legacy references
  static const darkPrimary = brandCrimson;
  static const darkAccent = brandBlush;
  static const darkDestructive = emergencyRed;
  static const lightPrimary = brandCrimson;
  static const lightAccent = Color(0xFFFDF2F8);
  static const lightDestructive = emergencyRed;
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

  static const PageTransitionsTheme _smoothTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData buildDarkTheme({bool highContrast = false}) {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    );
    final bgColor = highContrast ? const Color(0xFF000000) : AppColors.darkBackground;
    final cardColor = highContrast ? const Color(0xFF0D0A14) : AppColors.darkCard;
    final borderColor = highContrast ? Colors.white54 : AppColors.darkBorder;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgColor,
      pageTransitionsTheme: _smoothTransitions,
      dividerColor: borderColor,
      colorScheme: ColorScheme.dark(
        surface: bgColor,
        surfaceContainerHighest: AppColors.darkCardElevated,
        primary: AppColors.brandCrimson,
        onPrimary: Colors.white,
        secondary: AppColors.brandViolet,
        onSecondary: Colors.white,
        tertiary: AppColors.brandBlush,
        error: AppColors.emergencyRed,
        onError: Colors.white,
        onSurface: AppColors.darkForeground,
        onSurfaceVariant: highContrast ? Colors.white70 : AppColors.darkMutedForeground,
        outline: borderColor,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: AppColors.darkForeground,
        displayColor: AppColors.darkForeground,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.baseRadius,
          side: BorderSide(color: borderColor, width: highContrast ? 1.5 : 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCardElevated,
        labelStyle: const TextStyle(color: AppColors.darkMutedForeground, fontSize: 13.5),
        hintStyle: TextStyle(color: AppColors.darkMutedForeground.withValues(alpha: 0.65), fontSize: 13.5),
        prefixIconColor: AppColors.darkMutedForeground,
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
          borderSide: const BorderSide(color: AppColors.brandRose, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.brandCrimson.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.brandBlush,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            );
          }
          return const TextStyle(
            color: AppColors.darkMutedForeground,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.brandRose, size: 22);
          }
          return const IconThemeData(color: AppColors.darkMutedForeground, size: 22);
        }),
      ),
    );
  }

  static ThemeData buildLightTheme({bool highContrast = false}) {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.light().textTheme,
    );
    final bgColor = highContrast ? Colors.white : AppColors.lightBackground;
    final cardColor = AppColors.lightCard;
    final borderColor = highContrast ? Colors.black54 : AppColors.lightBorder;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgColor,
      pageTransitionsTheme: _smoothTransitions,
      dividerColor: borderColor,
      colorScheme: ColorScheme.light(
        surface: bgColor,
        surfaceContainerHighest: AppColors.lightCardElevated,
        primary: AppColors.brandCrimson,
        onPrimary: Colors.white,
        secondary: AppColors.brandViolet,
        onSecondary: Colors.white,
        tertiary: AppColors.brandRose,
        error: AppColors.emergencyRed,
        onError: Colors.white,
        onSurface: AppColors.lightForeground,
        onSurfaceVariant: highContrast ? Colors.black87 : AppColors.lightMutedForeground,
        outline: borderColor,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: AppColors.lightForeground,
        displayColor: AppColors.lightForeground,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.baseRadius,
          side: BorderSide(color: borderColor, width: highContrast ? 1.5 : 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightCardElevated,
        labelStyle: const TextStyle(color: AppColors.lightMutedForeground, fontSize: 13.5),
        hintStyle: TextStyle(color: AppColors.lightMutedForeground.withValues(alpha: 0.65), fontSize: 13.5),
        prefixIconColor: AppColors.lightMutedForeground,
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
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.brandCrimson.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.brandCrimson,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            );
          }
          return const TextStyle(
            color: AppColors.lightMutedForeground,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.brandCrimson, size: 22);
          }
          return const IconThemeData(color: AppColors.lightMutedForeground, size: 22);
        }),
      ),
    );
  }
}
