import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Shown while the router waits for the first auth state to resolve.
///
/// Purely presentational: the redirect decision lives in `app_router.dart`, so
/// this screen never navigates and cannot strand the user if that decision
/// changes.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
                  width: 104,
                  height: 104,
                  decoration: const BoxDecoration(
                    borderRadius: AppRadii.rXxl,
                    gradient: LinearGradient(
                      colors: AppColors.brandGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    size: 52,
                    color: Colors.white,
                  ),
                )
                .animate()
                .scale(
                  begin: const Offset(0.7, 0.7),
                  end: const Offset(1, 1),
                  duration: AppMotion.slow,
                  curve: AppMotion.overshoot,
                )
                .fadeIn(duration: AppMotion.normal),
            AppSpacing.vXxl,
            Text(
              AppConstants.appName,
              style: context.texts.headlineMedium,
            ).animate(delay: AppMotion.fast).fadeIn(duration: AppMotion.normal),
            AppSpacing.vXs,
            Text(
                  AppConstants.appTagline,
                  style: context.texts.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                )
                .animate(delay: AppMotion.normal)
                .fadeIn(duration: AppMotion.normal),
            AppSpacing.vGiant,
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                strokeCap: StrokeCap.round,
                color: context.colors.primary,
              ),
            ).animate(delay: AppMotion.slow).fadeIn(),
          ],
        ),
      ),
    );
  }
}
