import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Shown briefly while Firebase restores the previous session.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: AppPalette.of(context).brandGradient,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                size: 44,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'NPRO Smart Retail',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
