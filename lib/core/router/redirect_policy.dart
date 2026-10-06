import 'app_routes.dart';

/// The app's navigation gate, as a pure function.
///
/// Extracted from the `GoRouter` callback deliberately. The decision depends on
/// nothing but three facts, so testing it does not need a widget tree, a
/// navigator, fonts, or plugins — and a rule can be added here with a unit test
/// that runs in milliseconds instead of a widget test that has to boot the
/// whole app shell.
///
/// This is also the file to read to understand where the app sends people.
abstract final class RedirectPolicy {
  /// Returns the location to redirect to, or null to stay put.
  ///
  /// [isAuthResolved] is false only while the very first auth event is still in
  /// flight. Holding on the splash for that moment is what stops a signed-in
  /// user being bounced to the sign-in screen on every cold start.
  static String? evaluate({
    required String location,
    required bool isAuthResolved,
    required bool isSignedIn,
    required bool isOnboardingComplete,
  }) {
    final bool atSplash = location == AppRoutes.splash;
    final bool atOnboarding = location == AppRoutes.onboarding;
    final bool inAuthFlow = location.startsWith(AppRoutes.signIn);

    // 1. Wait for the first auth event before deciding anything.
    if (!isAuthResolved) return atSplash ? null : AppRoutes.splash;

    // 2. First run: onboarding outranks everything, including a deep link.
    if (!isOnboardingComplete) {
      return atOnboarding ? null : AppRoutes.onboarding;
    }

    // 3. Signed out: everything funnels into the sign-in flow, but movement
    //    *within* that flow (email, register, reset) is left alone.
    if (!isSignedIn) return inAuthFlow ? null : AppRoutes.signIn;

    // 4. Signed in: the pre-app screens are no longer reachable.
    if (atSplash || atOnboarding || inAuthFlow) return AppRoutes.home;

    // 5. Anywhere else is a legitimate destination.
    return null;
  }
}
