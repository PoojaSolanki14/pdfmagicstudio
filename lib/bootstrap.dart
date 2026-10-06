import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/firebase_options.dart';
import 'core/error/failure.dart';
import 'core/extensions/build_context_x.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/app_provider_observer.dart';
import 'core/providers/core_providers.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporting_service.dart';
import 'core/services/file_system_service.dart';
import 'core/services/preferences_service.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'database/isar_service.dart';

/// Starts the application.
///
/// The sequence matters:
///
///  1. bind the framework, so plugins are callable;
///  2. install the error handlers *before* anything that can throw, so a
///     failure during start-up is reported rather than lost;
///  3. resolve the services the first frame depends on — preferences (theme),
///     the database, and the file system;
///  4. hand them to Riverpod as overrides and run.
///
/// Firebase is initialised on a best-effort basis. A missing `firebase_options`
/// or an unreachable service must not stop a user opening the app, because
/// every tool here runs on-device; the app falls back to guest auth and local
/// telemetry instead.
Future<void> bootstrap() async {
  // The zone's error handler outlives bootstrap — it keeps receiving every
  // uncaught async error for the life of the process. Once the app is running,
  // an error must be reported and nothing more; tearing the UI down and
  // replacing it with a start-up failure screen would be a far worse outcome
  // than the error itself.
  bool appStarted = false;
  CrashReportingService? reporter;

  await runZonedGuarded<Future<void>>(
    () async {
      // The binding MUST be initialised inside this zone. Flutter asserts that
      // `ensureInitialized` and `runApp` share a zone: bindings capture the
      // ambient zone for their callbacks, so splitting them means zone-specific
      // configuration — error handling above all — applies inconsistently
      // depending on which zone happened to be active when a callback was
      // registered.
      //
      // `deferFirstFrame` then holds the native splash until the first Flutter
      // frame is ready, so there is no white flash between the two.
      final WidgetsBinding binding = WidgetsFlutterBinding.ensureInitialized()
        ..deferFirstFrame();

      bool firstFrameReleased = false;
      void releaseFirstFrame() {
        if (firstFrameReleased) return;
        firstFrameReleased = true;
        binding.allowFirstFrame();
      }

      // Start-up failures are caught here rather than in the zone handler,
      // because that handler runs in the *parent* zone — calling `runApp` from
      // it would reintroduce exactly the mismatch described above.
      try {
        await _startUp(
          releaseFirstFrame: releaseFirstFrame,
          onReporterReady: (CrashReportingService service) =>
              reporter = service,
        );
        appStarted = true;
      } catch (error, stackTrace) {
        AppLogger.fatal(
          'Bootstrap failed',
          error: error,
          stackTrace: stackTrace,
        );
        releaseFirstFrame();
        runApp(StartupFailureApp(error: error));
      }
    },
    (Object error, StackTrace stackTrace) {
      // Reached only for errors that escape asynchronously — an unawaited
      // future that rejects, a stream with no error handler. By this point the
      // UI is either running or already showing the failure screen, so the only
      // correct response is to report.
      final CrashReportingService? service = reporter;
      if (service != null) {
        unawaited(service.recordFatal(error, stackTrace));
      } else {
        AppLogger.fatal(
          appStarted
              ? 'Unhandled async error'
              : 'Unhandled error during start-up',
          error: error,
          stackTrace: stackTrace,
        );
      }
    },
  );
}

/// The start-up sequence proper. Runs inside the guarded zone.
Future<void> _startUp({
  required void Function() releaseFirstFrame,
  required void Function(CrashReportingService service) onReporterReady,
}) async {
  final bool firebaseReady = await _initialiseFirebase();

  final CrashReportingService crashReporting = CrashReportingService(
    isFirebaseAvailable: firebaseReady,
  );
  await crashReporting.initialise();
  onReporterReady(crashReporting);

  _installErrorHandlers(crashReporting);

  // Inter ships in the binary (see `AppTypography`). Runtime fetching stays off
  // so the type scale cannot vary with connectivity: on a cold, offline first
  // launch google_fonts would otherwise hand back the platform face, lay the
  // whole app out with its metrics, and re-lay it out when the download
  // finished — on the network some of these users do not have.
  GoogleFonts.config.allowRuntimeFetching = false;
  _registerFontLicence();

  await configureSystemChrome();

  // Resolved in parallel — they are independent, and start-up latency is the
  // one place where saving 40ms is actually visible.
  final List<Object> resolved = await Future.wait<Object>(<Future<Object>>[
    PreferencesService.create(),
    FileSystemService.create(),
    IsarService.open(),
  ]);

  final PreferencesService preferences = resolved[0] as PreferencesService;
  final FileSystemService fileSystem = resolved[1] as FileSystemService;
  final IsarService isar = resolved[2] as IsarService;

  final AnalyticsService analytics = AnalyticsService(
    isFirebaseAvailable: firebaseReady,
  );

  // Housekeeping that must not delay the first frame.
  unawaited(fileSystem.sweepTemp());

  AppLogger.info(
    'Bootstrap complete '
    '(flavour: ${AppConfig.flavor.name}, firebase: $firebaseReady)',
  );

  releaseFirstFrame();

  runApp(
    ProviderScope(
      observers: <ProviderObserver>[
        AppProviderObserver(
          onProviderError: (Failure failure, StackTrace stackTrace) =>
              unawaited(crashReporting.recordFailure(failure, stackTrace)),
        ),
      ],
      // The element type (`Override`) is library-private in Riverpod, so this
      // literal is deliberately left to inference.
      overrides: [
        preferencesServiceProvider.overrideWithValue(preferences),
        fileSystemServiceProvider.overrideWithValue(fileSystem),
        isarServiceProvider.overrideWithValue(isar),
        analyticsServiceProvider.overrideWithValue(analytics),
        crashReportingServiceProvider.overrideWithValue(crashReporting),
        firebaseAvailableProvider.overrideWithValue(firebaseReady),
      ],
      child: const PdfMagicStudioApp(),
    ),
  );
}

/// Adds Inter's licence to the ones the licences page lists.
///
/// Flutter collects a licence automatically for every *package* it links, which
/// is why the rest of that page fills itself in. A font copied into `assets/` is
/// not a package, so its licence arrives nowhere — and the OFL requires the text
/// to travel with anything that redistributes the font. Shipping the file inside
/// the binary without surfacing it does not satisfy that.
///
/// The callback is lazy: `LicenseRegistry` only drains it when someone opens the
/// page, so this costs nothing at start-up.
void _registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    final String text = await rootBundle.loadString(
      'assets/fonts/Inter-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const <String>['Inter'], text);
  });
}

/// Brings up Firebase, returning whether it is usable.
Future<bool> _initialiseFirebase() async {
  if (!DefaultFirebaseOptions.isConfigured) {
    AppLogger.warn(
      'Firebase is not configured — running with local auth and no telemetry. '
      'Run `flutterfire configure` to enable accounts and cloud features.',
    );
    return false;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAppCheck.instance.activate(
      providerAndroid: AppConfig.useAppCheckDebugProvider
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: AppConfig.useAppCheckDebugProvider
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
    );

    return true;
  } catch (error, stackTrace) {
    AppLogger.error(
      'Firebase initialisation failed — continuing without it',
      error: error,
      stackTrace: stackTrace,
    );
    return false;
  }
}

/// Routes framework and platform errors into the crash reporter.
void _installErrorHandlers(CrashReportingService crashReporting) {
  final FlutterExceptionHandler? previous = FlutterError.onError;

  FlutterError.onError = (FlutterErrorDetails details) {
    previous?.call(details);
    unawaited(crashReporting.recordFlutterError(details));
  };

  // Errors from the engine that never reach the Dart zone (platform channel
  // failures, for instance) arrive here.
  PlatformDispatcher.instance.onError = (Object error, StackTrace stackTrace) {
    unawaited(crashReporting.recordFatal(error, stackTrace));
    return true;
  };

  // Replace the red screen with something a user could act on. Debug builds
  // keep the default, which is far more useful while developing.
  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) =>
        const _InlineErrorView();
  }
}

/// Last-resort UI when start-up itself failed.
///
/// Standalone `MaterialApp` with no Riverpod and no router, because whatever
/// broke may well have been one of those.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    size: 56,
                    color: context.colors.error,
                  ),
                  AppSpacing.vXxl,
                  Text(
                    'PDF Magic Studio could not start',
                    style: context.texts.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vMd,
                  Text(
                    'Please close the app completely and open it again. If '
                    'this keeps happening, reinstalling will clear the '
                    'problem without touching your saved documents.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!kReleaseMode) ...<Widget>[
                    AppSpacing.vXxl,
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rMd,
                        color: context.colors.surfaceContainer,
                      ),
                      child: Text('$error', style: context.texts.bodySmall),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Replaces the release-mode red box with a neutral placeholder, so one broken
/// widget degrades a single row instead of defacing the whole screen.
class _InlineErrorView extends StatelessWidget {
  const _InlineErrorView();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: context.colors.onSurfaceVariant,
      ),
    );
  }
}
