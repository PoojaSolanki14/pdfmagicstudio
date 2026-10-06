import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/constants/app_constants.dart';
import 'core/logging/app_logger.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/cloud/providers/auto_backup.dart';
import 'features/files/providers/library_providers.dart';
import 'features/settings/providers/app_settings_controller.dart';

/// The application widget.
///
/// Deliberately thin: it resolves the router and the theme from Riverpod and
/// does almost nothing else. All start-up work happens in `bootstrap.dart`
/// before this is ever built, so the first frame is already correct rather than
/// being corrected a moment later.
///
/// The one exception is the lifecycle observer below, which needs a widget in
/// the tree because that is where Flutter delivers resume events.
class PdfMagicStudioApp extends ConsumerStatefulWidget {
  const PdfMagicStudioApp({super.key});

  @override
  ConsumerState<PdfMagicStudioApp> createState() => _PdfMagicStudioAppState();
}

class _PdfMagicStudioAppState extends ConsumerState<PdfMagicStudioApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Deferred past the first frame: neither of these has anything to do with
    // what the user is about to see, and start-up latency is the one place
    // where saving 40ms is actually visible.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onForeground());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) _onForeground();
  }

  /// Housekeeping that belongs to "the app is in front of the user again".
  ///
  /// Both halves are best-effort and neither may interrupt anything: a file
  /// deleted from outside the app should show as missing rather than fail when
  /// opened, and an automatic backup the user did not ask for must not put a
  /// dialog in front of them. Errors are logged and go no further.
  void _onForeground() {
    if (!mounted) return;

    unawaited(
      ref.read(libraryActionsProvider.notifier).reconcile().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        AppLogger.warn(
          'Library reconciliation skipped',
          error: error,
          stackTrace: stackTrace,
        );
      }),
    );

    unawaited(
      ref.read(autoBackupServiceProvider).runIfDue().then((
        AutoBackupSkip? skipped,
      ) {
        if (skipped != null) {
          AppLogger.debug('Automatic backup skipped', data: skipped.name);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,

      // Clamp text scaling. Accessibility settings must be honoured, but a
      // 2.0x factor turns a PDF page-thumbnail grid into unusable overlap, so
      // the upper bound is capped where the layouts still hold.
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.6,
            ),
          ),
          child: AppConfig.isProduction ? child! : _FlavorBanner(child: child!),
        );
      },
    );
  }
}

/// Corner ribbon marking non-production builds, so a staging APK is never
/// mistaken for the real thing during testing.
class _FlavorBanner extends StatelessWidget {
  const _FlavorBanner({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Banner(
        message: AppConfig.bannerLabel,
        location: BannerLocation.topEnd,
        color: Theme.of(context).colorScheme.secondary,
        child: child,
      ),
    );
  }
}

/// System UI styling applied once at start-up.
///
/// Edge-to-edge with transparent bars, so the app's own surfaces reach the
/// screen edges — the status and navigation bar icon colours are then driven
/// per-screen by `AppBarTheme.systemOverlayStyle`.
Future<void> configureSystemChrome() async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
}
