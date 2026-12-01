import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_scaffold.dart';

/// Shown for a moment on app start while the saved session is restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppScaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_available_rounded, size: 72, color: AppColors.brand800),
            const SizedBox(height: 12),
            Text(
              'EventSphere',
              style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}