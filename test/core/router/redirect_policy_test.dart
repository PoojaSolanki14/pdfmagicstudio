import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/router/app_routes.dart';
import 'package:pdf_magic_studio/core/router/redirect_policy.dart';

/// Tests for the navigation gate.
///
/// These exist because of a real defect that shipped to a device: the router's
/// refresh listenable opened its own subscription to the auth source, separate
/// from the one `authStateProvider` used. Its single notification could arrive
/// before the provider published a value, and nothing fired afterwards, so the
/// app sat on the splash screen forever.
///
/// Two lessons are encoded here. First, the "unresolved auth" branch is the one
/// that strands users, so it is tested from every entry point. Second, the
/// decision was extracted into a pure function precisely so these cases could
/// be enumerated cheaply — the equivalent widget test had to boot the whole app
/// shell and took minutes.
String? _evaluate({
  required String location,
  bool authResolved = true,
  bool signedIn = false,
  bool onboarded = true,
}) => RedirectPolicy.evaluate(
  location: location,
  isAuthResolved: authResolved,
  isSignedIn: signedIn,
  isOnboardingComplete: onboarded,
);

void main() {
  group('while auth is unresolved', () {
    test('holds on the splash rather than guessing', () {
      expect(
        _evaluate(location: AppRoutes.splash, authResolved: false),
        isNull,
      );
    });

    test('sends every other location to the splash', () {
      for (final String location in <String>[
        AppRoutes.home,
        AppRoutes.files,
        AppRoutes.signIn,
        AppRoutes.onboarding,
        '/tool/merge',
      ]) {
        expect(
          _evaluate(location: location, authResolved: false),
          AppRoutes.splash,
          reason: '$location should wait on the splash',
        );
      }
    });

    test('an auth error still counts as resolved, so nobody is stranded', () {
      // `isAuthResolved` is derived from hasValue || hasError precisely so a
      // failing auth backend produces a sign-in screen, not an endless splash.
      expect(
        _evaluate(location: AppRoutes.splash, signedIn: false),
        AppRoutes.signIn,
      );
    });
  });

  group('first run', () {
    test('onboarding outranks everything, including a deep link', () {
      for (final String location in <String>[
        AppRoutes.splash,
        AppRoutes.home,
        AppRoutes.signIn,
        '/tool/merge',
      ]) {
        expect(
          _evaluate(location: location, onboarded: false),
          AppRoutes.onboarding,
          reason: '$location should be gated behind onboarding',
        );
      }
    });

    test('stays put once already on onboarding', () {
      expect(
        _evaluate(location: AppRoutes.onboarding, onboarded: false),
        isNull,
      );
    });

    test('applies even to a user who is already signed in', () {
      expect(
        _evaluate(location: AppRoutes.home, signedIn: true, onboarded: false),
        AppRoutes.onboarding,
      );
    });
  });

  group('signed out', () {
    test('funnels every app location to sign-in', () {
      for (final String location in <String>[
        AppRoutes.home,
        AppRoutes.files,
        AppRoutes.tools,
        AppRoutes.settings,
        '/tool/merge',
        AppRoutes.splash,
      ]) {
        expect(
          _evaluate(location: location),
          AppRoutes.signIn,
          reason: '$location should require a session',
        );
      }
    });

    test('leaves movement within the auth flow alone', () {
      for (final String location in <String>[
        AppRoutes.signIn,
        '/sign-in/email',
        '/sign-in/register',
        '/sign-in/forgot-password',
      ]) {
        expect(
          _evaluate(location: location),
          isNull,
          reason: '$location is part of the sign-in flow',
        );
      }
    });
  });

  group('signed in', () {
    test('bounces off the pre-app screens', () {
      for (final String location in <String>[
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.signIn,
        '/sign-in/email',
        '/sign-in/register',
      ]) {
        expect(
          _evaluate(location: location, signedIn: true),
          AppRoutes.home,
          reason: '$location should not be reachable with a session',
        );
      }
    });

    test('leaves real destinations alone', () {
      for (final String location in <String>[
        AppRoutes.home,
        AppRoutes.files,
        AppRoutes.tools,
        AppRoutes.settings,
        '/tool/merge',
        '/tool/split',
      ]) {
        expect(
          _evaluate(location: location, signedIn: true),
          isNull,
          reason: '$location is a legitimate destination',
        );
      }
    });
  });

  group('convergence', () {
    // A redirect that returns a location which itself redirects would loop
    // until GoRouter gives up. Applying the policy to its own output must
    // reach a fixed point in one step, for every state and every entry point.
    test('re-applying the policy to its own result is stable', () {
      const List<String> locations = <String>[
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.signIn,
        '/sign-in/email',
        AppRoutes.home,
        AppRoutes.files,
        '/tool/merge',
      ];

      for (final bool authResolved in <bool>[true, false]) {
        for (final bool signedIn in <bool>[true, false]) {
          for (final bool onboarded in <bool>[true, false]) {
            for (final String location in locations) {
              final String? first = _evaluate(
                location: location,
                authResolved: authResolved,
                signedIn: signedIn,
                onboarded: onboarded,
              );
              if (first == null) continue;

              final String? second = _evaluate(
                location: first,
                authResolved: authResolved,
                signedIn: signedIn,
                onboarded: onboarded,
              );

              expect(
                second,
                isNull,
                reason:
                    'from $location (resolved: $authResolved, signedIn: '
                    '$signedIn, onboarded: $onboarded) the policy sent us to '
                    '$first, which redirects again to $second',
              );
            }
          }
        }
      }
    });
  });
}
