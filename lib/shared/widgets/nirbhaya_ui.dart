import 'package:flutter/material.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';

/// Unified brand emblem container matching the signature rose-to-violet emblem glow.
class NirbhayaEmblemFrame extends StatelessWidget {
  final double size;
  final double borderRadius;
  final bool showGlow;

  const NirbhayaEmblemFrame({
    super.key,
    this.size = 84,
    this.borderRadius = 24,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: AppColors.brandGradient,
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppColors.brandRose.withValues(alpha: 0.28),
                  blurRadius: 24,
                  spreadRadius: 1,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 2.5),
        child: Image.asset(
          'assets/images/Nirbhaya-Emblem.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Consistent tracked section header used across Home, Settings, Profile, and Resources.
class AppSectionLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const AppSectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(bottom: 10, left: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: context.isDark ? AppColors.brandBlush.withValues(alpha: 0.8) : AppColors.brandCrimson,
        ),
      ),
    );
  }
}

/// Uniform restrained monochrome-rose icon container (eliminates rainbow clutter).
class MonochromeIconBox extends StatelessWidget {
  final IconData icon;
  final Color? tint;
  final double size;
  final double boxSize;

  const MonochromeIconBox({
    super.key,
    required this.icon,
    this.tint,
    this.size = 18,
    this.boxSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTint = tint ?? (context.isDark ? AppColors.brandBlush : AppColors.brandCrimson);
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: context.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.hairlineBorder),
      ),
      child: Icon(icon, size: size, color: effectiveTint),
    );
  }
}
