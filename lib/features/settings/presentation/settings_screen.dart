import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/build_phase.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/app_info_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../cloud/providers/backup_providers.dart';
import '../../premium/domain/entitlement.dart';
import '../../premium/providers/premium_providers.dart';
import '../providers/app_settings_controller.dart';

/// Settings, grouped by what the user is trying to change rather than by which
/// subsystem owns the flag.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(appSettingsProvider);
    final AppSettingsController controller = ref.read(
      appSettingsProvider.notifier,
    );
    final AppUser? user = ref.watch(currentUserProvider);
    final DateTime? lastBackupAt = ref.watch(lastBackupAtProvider);

    // The toggle is offered only where it could do something. A guest session
    // has nowhere durable to back up to, and greying the switch with a reason
    // is better than letting someone turn on a promise the app cannot keep.
    final bool canBackUp =
        ref.watch(backupAvailableProvider) && (user?.canSync ?? false);

    final bool isPro = ref.watch(isProProvider);
    final int remaining = ref.watch(remainingOperationsProvider);
    final bool isComplimentaryPro = ref.watch(
      entitlementProvider.select((Entitlement e) => e.isComplimentary),
    );
    final bool comesWithAccount = ref.watch(proComesWithAccountProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageGutter.left,
                AppSpacing.lg,
                context.pageGutter.right,
                AppSpacing.lg,
              ),
              child: Text('Settings', style: context.texts.headlineMedium),
            ),

            _AccountCard(user: user),

            _SettingsSection(
              title: 'Appearance',
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.brightness_6_rounded),
                  title: const Text('Theme'),
                  subtitle: Text(switch (settings.themeMode) {
                    ThemeMode.light => 'Light',
                    ThemeMode.dark => 'Dark',
                    ThemeMode.system => 'Match device',
                  }),
                  trailing: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                        tooltip: 'Light',
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        tooltip: 'Match device',
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                        tooltip: 'Dark',
                      ),
                    ],
                    selected: <ThemeMode>{settings.themeMode},
                    onSelectionChanged: (Set<ThemeMode> selection) =>
                        controller.setThemeMode(selection.first),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration_rounded),
                  title: const Text('Haptic feedback'),
                  subtitle: const Text('Subtle vibration on actions'),
                  value: settings.hapticsEnabled,
                  onChanged: (bool value) =>
                      controller.setHaptics(enabled: value),
                ),
              ],
            ),

            _SettingsSection(
              title: 'Privacy',
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.insights_rounded),
                  title: const Text('Usage analytics'),
                  subtitle: const Text(
                    'Anonymous counts only — never file names or contents',
                  ),
                  value: settings.analyticsOptIn,
                  onChanged: (bool value) =>
                      controller.setAnalyticsOptIn(enabled: value),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.bug_report_rounded),
                  title: const Text('Crash reports'),
                  subtitle: const Text(
                    'Send diagnostics when something goes wrong',
                  ),
                  value: settings.crashReportingOptIn,
                  onChanged: (bool value) =>
                      controller.setCrashReportingOptIn(enabled: value),
                ),
              ],
            ),

            _SettingsSection(
              title: 'Security',
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.lock_rounded),
                  title: const Text('App lock'),
                  subtitle: const Text(
                    'Require unlock when the app is reopened',
                  ),
                  value: settings.appLockEnabled,
                  onChanged: (bool value) =>
                      controller.setAppLock(enabled: value),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Biometric unlock'),
                  subtitle: const Text('Use Face ID, Touch ID or fingerprint'),
                  value: settings.appLockBiometric,
                  onChanged: settings.appLockEnabled
                      ? (bool value) =>
                            controller.setAppLockBiometric(enabled: value)
                      : null,
                ),
              ],
            ),

            _SettingsSection(
              title: 'Plan',
              children: <Widget>[
                ListTile(
                  leading: Icon(
                    Icons.workspace_premium_rounded,
                    color: isPro ? context.colors.primary : null,
                  ),
                  title: Text(isPro ? 'Pro' : 'Free'),
                  // The free row names the way out as well as the count. A user
                  // who reads "2 of 5 left" and nothing else has no reason to
                  // know the limit is lifted by signing in rather than paying.
                  subtitle: Text(
                    switch ((isPro, isComplimentaryPro, comesWithAccount)) {
                      (true, true, _) =>
                        'Included with your account — every tool unlocked, no '
                            'daily limit',
                      (true, false, _) => 'Every tool unlocked, no daily limit',
                      (false, _, true) =>
                        '$remaining of ${AppConstants.freeDailyOperations} '
                            'operations left today — Pro is free with an '
                            'account',
                      (false, _, false) =>
                        '$remaining of ${AppConstants.freeDailyOperations} '
                            'operations left today',
                    },
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(AppRoutes.premiumName),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_rounded),
                  title: const Text('Tell me when a job finishes'),
                  // Says what it is for. "Notifications" alone gets switched off
                  // by people who assume it means marketing.
                  subtitle: const Text(
                    'A notification when a long operation finishes while you '
                    'are in another app',
                  ),
                  value: settings.notificationsEnabled,
                  onChanged: (bool value) =>
                      _setNotifications(context, ref, enabled: value),
                ),
              ],
            ),

            _SettingsSection(
              title: 'Cloud',
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.cloud_download_rounded),
                  title: const Text('Import from cloud'),
                  subtitle: const Text(
                    'Browse Google Drive and bring documents in',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(
                    AppRoutes.toolName,
                    pathParameters: <String, String>{'toolId': 'cloud-import'},
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_rounded),
                  title: const Text('Cloud backup'),
                  subtitle: Text(_backupSubtitle(user, lastBackupAt)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(
                    AppRoutes.toolName,
                    pathParameters: <String, String>{'toolId': 'cloud-backup'},
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.schedule_rounded),
                  title: const Text('Back up automatically'),
                  // States the direction rather than saying "sync", because
                  // pulling documents onto a device unasked is a surprise — the
                  // automatic pass only ever sends. It also says *when*, since
                  // it runs on opening the app rather than on a schedule, and a
                  // phone that never opens the app would otherwise be silently
                  // not backed up.
                  subtitle: const Text(
                    'Sends new documents up on Wi-Fi when you open the app. '
                    'Never pulls anything down on its own',
                  ),
                  value: settings.autoBackupEnabled,
                  onChanged: canBackUp
                      ? (bool value) => controller.setAutoBackup(enabled: value)
                      : null,
                ),
              ],
            ),

            _SettingsSection(
              title: 'Storage',
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded),
                  title: const Text('Clear temporary files'),
                  subtitle: const Text(
                    'Removes intermediate files left by processing',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _clearTemp(context, ref),
                ),
              ],
            ),

            _SettingsSection(
              title: 'About',
              children: <Widget>[
                const _VersionTile(),
                ListTile(
                  leading: const Icon(Icons.balance_rounded),
                  title: const Text('Open-source licences'),
                  subtitle: const Text('The software this app is built on'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showLicences(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _open(context, AppConstants.privacyPolicyUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of service'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _open(context, AppConstants.termsUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.mail_outline_rounded),
                  title: const Text('Contact support'),
                  subtitle: const Text(AppConstants.supportEmail),
                  onTap: () =>
                      _open(context, 'mailto:${AppConstants.supportEmail}'),
                ),
              ],
            ),

            if (user != null)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.pageGutter.left,
                  vertical: AppSpacing.xxl,
                ),
                child: OutlinedButton.icon(
                  onPressed: () => _signOut(context, ref),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(user.isGuest ? 'End guest session' : 'Sign out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.error,
                    side: BorderSide(
                      color: context.colors.error.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Turns job notifications on, asking the OS only when switching *on*.
  ///
  /// The permission prompt is deferred to here rather than fired at start-up.
  /// A notification prompt before the user has run anything is the one everyone
  /// denies, and Android only asks once — so the cost of asking too early is
  /// losing the capability permanently.
  static Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref, {
    required bool enabled,
  }) async {
    final AppSettingsController controller = ref.read(
      appSettingsProvider.notifier,
    );

    if (!enabled) {
      await controller.setNotifications(enabled: false);
      return;
    }

    final bool granted = await ref
        .read(notificationServiceProvider)
        .requestPermission();

    await controller.setNotifications(enabled: granted);

    if (granted || !context.mounted) return;
    AppFeedback.info(
      context,
      'Notifications are turned off for this app in system settings. Turning '
      'them on there is the only way to enable this.',
    );
  }

  /// What the backup row says under its title.
  ///
  /// Names the account state before the timestamp, because "2 days ago" beside a
  /// guest session would imply something is being backed up when nothing is.
  static String _backupSubtitle(AppUser? user, DateTime? lastBackupAt) {
    if (user == null || !user.canSync) {
      return 'Needs an account that survives a reinstall';
    }
    return lastBackupAt == null
        ? 'Not backed up yet'
        : 'Last run ${lastBackupAt.asRelativeLabel}';
  }

  Future<void> _clearTemp(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Clear temporary files?',
      message:
          'This removes intermediate files created while processing. Your '
          'documents are not affected.',
      confirmLabel: 'Clear',
      icon: Icons.cleaning_services_rounded,
    );
    if (!confirmed || !context.mounted) return;

    await ref.read(fileSystemServiceProvider).purgeTemp();
    if (!context.mounted) return;
    AppFeedback.success(context, 'Temporary files cleared');
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Sign out?',
      message:
          'Files saved on this device stay where they are. You can sign back '
          'in at any time.',
      confirmLabel: 'Sign out',
      isDestructive: true,
      icon: Icons.logout_rounded,
    );
    if (!confirmed) return;
    await ref.read(authControllerProvider.notifier).signOut();
  }

  /// Flutter's own licences page, seeded with what the app knows about itself.
  ///
  /// The page collects a licence for every package linked into the binary, plus
  /// the ones registered by hand in `bootstrap` — Inter's, which arrives as an
  /// asset rather than a package and whose licence requires it to be shown.
  ///
  /// Not routed: it is a leaf with no state worth restoring, and giving it a URL
  /// would mean the router's redirect gate has an opinion about it.
  static void _showLicences(BuildContext context, WidgetRef ref) {
    // Read, not watch: this fires once, from a tap. Whatever the version future
    // has resolved to by now is what the page shows, and if it has not resolved
    // the page simply omits the line rather than waiting for it.
    final AppRelease? release = ref.read(appReleaseProvider).value;

    showLicensePage(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: release?.label,
      applicationLegalese: AppConstants.legalese,
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);
    final bool launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      AppFeedback.error(context, 'Could not open that link');
    }
  }
}

/// The version row.
///
/// Reads the number off the running binary rather than a constant, so it cannot
/// disagree with what the store shows. Until the plan is finished it also names
/// the phase — that line is what tells someone why a tool they can see is not
/// yet a tool they can open — and it retires itself when the last phase ships
/// rather than sitting there reading "12 of 12" forever.
class _VersionTile extends ConsumerWidget {
  const _VersionTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AppRelease> release = ref.watch(appReleaseProvider);
    final bool planInProgress = !BuildPhase.isPlanComplete;

    // A dash while the platform channel answers, rather than a spinner: this
    // resolves in a frame or two, and a shimmer on one line of text draws more
    // attention to the wait than the wait deserves.
    final String version = release.value?.label ?? '—';
    final String phase =
        'Phase ${BuildPhase.current} of ${BuildPhase.total} — '
        '${BuildPhase.nameOf(BuildPhase.current)}';

    return ListTile(
      leading: const Icon(Icons.info_outline_rounded),
      title: const Text('Version'),
      subtitle: Text(planInProgress ? '$version\n$phase' : version),
      isThreeLine: planInProgress,
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: context.pageGutter.left),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rLg,
        color: context.colors.surface,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 26,
            backgroundColor: context.colors.primary.withValues(alpha: 0.12),
            foregroundImage: user?.photoUrl == null
                ? null
                : NetworkImage(user!.photoUrl!),
            // Without a handler a failed decode is rethrown as a framework
            // error; Google's avatar URLs 403 often enough (expired signature,
            // rate limit) that the initials underneath are the expected
            // outcome, not a crash worth reporting.
            onForegroundImageError: user?.photoUrl == null
                ? null
                : (Object _, StackTrace? _) {},
            child: Text(
              user?.initials ?? 'G',
              style: context.texts.titleMedium?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  user?.label ?? 'Not signed in',
                  style: context.texts.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  user?.canSync ?? false
                      ? 'Cloud sync available'
                      : 'On this device only',
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.pageGutter.left,
            AppSpacing.xxl,
            context.pageGutter.right,
            AppSpacing.sm,
          ),
          child: Text(
            title,
            style: context.texts.labelMedium?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}
