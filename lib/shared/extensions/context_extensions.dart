import 'package:flutter/material.dart';
import 'package:nirbhaya/app/theme.dart';

extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => theme.colorScheme;
  TextTheme get textTheme => theme.textTheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  double get screenWidth => mediaQuery.size.width;
  double get screenHeight => mediaQuery.size.height;
  bool get isDark => theme.brightness == Brightness.dark;
  bool get isWideScreen => screenWidth > 900;
  bool get isTablet => screenWidth > 600 && screenWidth <= 900;
  bool get isMobile => screenWidth <= 600;

  Color get surfaceCard => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get surfaceElevated => isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
  Color get hairlineBorder => isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get ink => colorScheme.onSurface;
  Color get mutedInk => colorScheme.onSurfaceVariant;

  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? AppColors.emergencyRed : const Color(0xFF1F182D),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
