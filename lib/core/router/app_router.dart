import 'package:animations/animations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/domain/app_user.dart';
import '../../features/authentication/presentation/email_auth_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/authentication/providers/auth_providers.dart';
import '../../features/files/presentation/files_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/providers/onboarding_controller.dart';
import '../../features/premium/presentation/paywall_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/tools/presentation/tool_host_screen.dart';
import '../../features/tools/presentation/tools_screen.dart';
import '../../features/viewer/presentation/pdf_viewer_screen.dart';
import '../logging/app_logger.dart';
import '../widgets/state_views.dart';
import 'app_routes.dart';
import 'redirect_policy.dart';
import 'route_transitions.dart';
import 'router_refresh.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _homeNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'home',
);
final GlobalKey<NavigatorState> _filesNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'files',
);
final GlobalKey<NavigatorState> _toolsNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'tools',
);
final GlobalKey<NavigatorState> _settingsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'settings');

/// The application router.
///
/// All gating lives in one `redirect`, which is the only way to keep the
/// splash → onboarding → sign-in → home sequence honest. Screens never decide
/// where to go next; they change state, and the redirect reacts. That means a
/// deep link into `/tool/merge` from a cold start still passes through the same
/// checks instead of landing behind an unauthenticated shell.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final RouterRefreshNotifier refresh = RouterRefreshNotifier();

  // Every provider the redirect reads must be able to trigger a re-evaluation.
  // Listening to the providers themselves — rather than to the underlying
  // sources — guarantees the refresh fires *after* the value the redirect will
  // read has been published.
  //
  // `fireImmediately` starts the auth stream now, so the very first redirect
  // sees a subscription already in flight instead of an inert provider.
  ref
    ..onDispose(refresh.dispose)
    ..listen<AsyncValue<AppUser?>>(
      authStateProvider,
      (AsyncValue<AppUser?>? previous, AsyncValue<AppUser?> next) =>
          refresh.refresh(),
      fireImmediately: true,
    )
    ..listen<bool>(
      onboardingCompleteProvider,
      (bool? previous, bool next) => refresh.refresh(),
    );

  final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: refresh,

    // The decision itself lives in `RedirectPolicy`, which is a pure function
    // and is unit-tested exhaustively. This callback only gathers the inputs.
    redirect: (BuildContext context, GoRouterState state) {
      final AsyncValue<AppUser?> auth = ref.read(authStateProvider);

      return RedirectPolicy.evaluate(
        location: state.matchedLocation,
        isAuthResolved: auth.hasValue || auth.hasError,
        isSignedIn: auth.value != null,
        isOnboardingComplete: ref.read(onboardingCompleteProvider),
      );
    },

    errorBuilder: (BuildContext context, GoRouterState state) {
      AppLogger.warn('Unmatched route: ${state.uri}');
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateView(
          icon: Icons.explore_off_rounded,
          title: 'Page not found',
          message: 'We could not find "${state.uri.path}".',
          actionLabel: 'Go home',
          onAction: () => context.goNamed(AppRoutes.homeName),
        ),
      );
    },

    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splashName,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            RouteTransitions.none<void>(
              child: const SplashScreen(),
              state: state,
            ),
      ),

      GoRoute(
        path: AppRoutes.onboarding,
        name: AppRoutes.onboardingName,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            RouteTransitions.fadeThrough<void>(
              child: const OnboardingScreen(),
              state: state,
            ),
      ),

      GoRoute(
        path: AppRoutes.signIn,
        name: AppRoutes.signInName,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            RouteTransitions.fadeThrough<void>(
              child: const SignInScreen(),
              state: state,
            ),
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.emailSignIn,
            name: AppRoutes.emailSignInName,
            pageBuilder: (BuildContext context, GoRouterState state) =>
                RouteTransitions.sharedAxis<void>(
                  child: const EmailAuthScreen(mode: EmailAuthMode.signIn),
                  state: state,
                ),
          ),
          GoRoute(
            path: AppRoutes.register,
            name: AppRoutes.registerName,
            pageBuilder: (BuildContext context, GoRouterState state) =>
                RouteTransitions.sharedAxis<void>(
                  child: const EmailAuthScreen(mode: EmailAuthMode.register),
                  state: state,
                ),
          ),
          GoRoute(
            path: AppRoutes.forgotPassword,
            name: AppRoutes.forgotPasswordName,
            pageBuilder: (BuildContext context, GoRouterState state) =>
                RouteTransitions.sharedAxis<void>(
                  child: const EmailAuthScreen(
                    mode: EmailAuthMode.resetPassword,
                  ),
                  state: state,
                ),
          ),
        ],
      ),

      // The reader is full-screen: it sits on the root navigator so the bottom
      // bar does not steal 68px from a page the user is trying to read.
      GoRoute(
        path: AppRoutes.viewer,
        name: AppRoutes.viewerName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final int? fileId = int.tryParse(
            state.pathParameters['fileId'] ?? '',
          );
          // `?page=` is optional and 0-indexed. An AI citation supplies it so
          // the tap lands on the cited page; everything else omits it and the
          // reader restores the remembered position instead.
          final int? page = int.tryParse(
            state.uri.queryParameters['page'] ?? '',
          );

          return RouteTransitions.fadeScale<void>(
            state: state,
            child: fileId == null
                ? const _InvalidViewerTarget()
                : PdfViewerScreen(fileId: fileId, initialPage: page),
          );
        },
      ),

      // The paywall sits on the root navigator too: it is reached from a
      // blocked gate deep inside a tool, and it must cover that tool rather
      // than appear inside its chrome.
      GoRoute(
        path: AppRoutes.premium,
        name: AppRoutes.premiumName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            RouteTransitions.sharedAxis<void>(
              state: state,
              type: SharedAxisTransitionType.vertical,
              child: const PaywallScreen(),
            ),
      ),

      // The tool host sits on the root navigator so it covers the bottom bar —
      // a tool is a focused task, not a fifth tab.
      GoRoute(
        path: AppRoutes.tool,
        name: AppRoutes.toolName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (BuildContext context, GoRouterState state) =>
            RouteTransitions.sharedAxis<void>(
              state: state,
              type: SharedAxisTransitionType.scaled,
              child: ToolHostScreen(
                toolId: state.pathParameters['toolId'] ?? '',
              ),
            ),
      ),

      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) => AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                name: AppRoutes.homeName,
                pageBuilder: (BuildContext context, GoRouterState state) =>
                    RouteTransitions.none<void>(
                      child: const HomeScreen(),
                      state: state,
                    ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _filesNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.files,
                name: AppRoutes.filesName,
                pageBuilder: (BuildContext context, GoRouterState state) =>
                    RouteTransitions.none<void>(
                      child: const FilesScreen(),
                      state: state,
                    ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _toolsNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.tools,
                name: AppRoutes.toolsName,
                pageBuilder: (BuildContext context, GoRouterState state) =>
                    RouteTransitions.none<void>(
                      child: const ToolsScreen(),
                      state: state,
                    ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _settingsNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.settings,
                name: AppRoutes.settingsName,
                pageBuilder: (BuildContext context, GoRouterState state) =>
                    RouteTransitions.none<void>(
                      child: const SettingsScreen(),
                      state: state,
                    ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
}, name: 'router');

/// Reached only when a deep link carries a non-numeric document id.
class _InvalidViewerTarget extends StatelessWidget {
  const _InvalidViewerTarget();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: EmptyStateView(
        icon: Icons.link_off_rounded,
        title: 'That link is not valid',
        message: 'The document reference in the link could not be read.',
        actionLabel: 'Go to your files',
        onAction: () => context.goNamed(AppRoutes.filesName),
      ),
    );
  }
}
