import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Soft green gradient with glows, same look as the web panel background.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark ? AppColors.darkGradient : AppColors.lightGradient,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: _Glow(color: AppColors.brand500, size: 280, opacity: isDark ? 0.18 : 0.35),
          ),
          Positioned(
            top: 260,
            right: -120,
            child: _Glow(color: AppColors.brand300, size: 300, opacity: isDark ? 0.10 : 0.30),
          ),
          Positioned(
            bottom: -110,
            left: -40,
            child: _Glow(color: AppColors.brand700, size: 300, opacity: isDark ? 0.20 : 0.30),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.opacity});

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(opacity), color.withOpacity(0)],
          ),
        ),
      ),
    );
  }
}