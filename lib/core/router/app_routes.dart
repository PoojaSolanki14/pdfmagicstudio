/// Every navigable location in the app, in one place.
///
/// `path` values are what GoRouter matches; `name` values are what the app
/// calls (`context.goNamed(AppRoutes.homeName)`) so a path can be restructured
/// without touching call sites.
abstract final class AppRoutes {
  // --- Bootstrap ------------------------------------------------------------

  static const String splash = '/splash';
  static const String splashName = 'splash';

  static const String onboarding = '/onboarding';
  static const String onboardingName = 'onboarding';

  // --- Authentication -------------------------------------------------------

  static const String signIn = '/sign-in';
  static const String signInName = 'signIn';

  static const String emailSignIn = 'email';
  static const String emailSignInName = 'emailSignIn';

  static const String register = 'register';
  static const String registerName = 'register';

  static const String forgotPassword = 'forgot-password';
  static const String forgotPasswordName = 'forgotPassword';

  // --- Shell branches -------------------------------------------------------

  static const String home = '/home';
  static const String homeName = 'home';

  static const String files = '/files';
  static const String filesName = 'files';

  static const String tools = '/tools';
  static const String toolsName = 'tools';

  static const String settings = '/settings';
  static const String settingsName = 'settings';

  // --- Full-screen destinations --------------------------------------------

  /// Full-screen reader for one library document.
  static const String viewer = '/viewer/:fileId';
  static const String viewerName = 'viewer';

  static String viewerPath(int fileId) => '/viewer/$fileId';

  static const String search = '/search';
  static const String searchName = 'search';

  static const String premium = '/premium';
  static const String premiumName = 'premium';

  static const String appLock = '/app-lock';
  static const String appLockName = 'appLock';

  /// Host route for every PDF tool. The `toolId` segment resolves against
  /// `PdfToolCatalog`, which owns the tool's metadata and its screen builder.
  static const String tool = '/tool/:toolId';
  static const String toolName = 'tool';

  static String toolPath(String toolId) => '/tool/$toolId';

  // --- Settings sub-pages ---------------------------------------------------

  static const String appearance = 'appearance';
  static const String appearanceName = 'appearance';

  static const String security = 'security';
  static const String securityName = 'security';

  static const String storage = 'storage';
  static const String storageName = 'storage';

  static const String about = 'about';
  static const String aboutName = 'about';
}
