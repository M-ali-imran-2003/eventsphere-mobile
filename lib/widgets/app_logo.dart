import 'package:flutter/material.dart';

/// EventSphere logo: colored version in light mode, white version in dark mode.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 80});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Image.asset(
      isDark ? 'assets/images/logo_white.png' : 'assets/images/logo_color.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'EventSphere',
    );
  }
}