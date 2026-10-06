import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../convert/presentation/widgets/choice_cards.dart';
import '../domain/backup.dart';
import '../domain/backup_run.dart';
import '../providers/backup_providers.dart';
import 'widgets/backup_plan_view.dart';

/// Library backup and restore.
///
/// **Plan, then run.** The screen works out what would move and shows it — how
/// many files, how many megabytes, what is being left out and why — before
/// anything is committed to. That is unusual for a sync screen and it is the
/// whole design: the decision "not now, I am on cellular" is one only the user
/// can make, and they can only make it if they are told first.
///
/// **Conflicts are avoided rather than resolved.** No tool in this app edits a
/// document in place; every one writes a new file. So two devices can never hold
/// different bytes under the same content hash, and there is no content conflict
/// to arbitrate. The three fields that *can* differ — favourite, tags, reading
/// position — merge rather than overwrite, and the screen states the cost of
/// that: un-favouriting and removing a tag stay local.
///
/// **A sync never deletes.** A document present in the cloud and absent here is
/// downloaded, never removed from the cloud, because "missing from this device"
/// is far more often a device that has not synced yet than a deliberate removal.
/// Deleting is a separate button that says exactly what it does.
class CloudBackupScreen extends ConsumerStatefulWidget {
  const CloudBackupScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<CloudBackupScreen> createState() => _CloudBackupScreenState();
}

class _CloudBackupScreenState extends ConsumerState<CloudBackupScreen> {
  @override
  void initState() {
    super.initState();
    // A previous visit's report must not greet the user as though they had just
    // run. Deferred because a provider cannot be written to during build, and
    // gated on availability because the controller reads bootstrap-supplied
    // services that a build without a backup service never resolves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(backupAvailableProvider)) return;
      ref.read(backupRunProvider.notifier).clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(backupAvailableProvider)) {
      return _UnavailableScreen(tool: widget.tool);
    }

    final AppUser? user = ref.watch(currentUserProvider);
    if (user == null || !user.canSync) {
      return _NoDurableAccountScreen(tool: widget.tool, user: user);
    }

    final BackupRun run = ref.watch(backupRunProvider);

    return PopScope<void>(
      canPop: !run.isBusy,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop) {
          AppFeedback.info(
            context,
            'The pass is still going. Stop it first if you need to leave.',
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.tool.label),
          actions: <Widget>[
            if (run.hasFinished)
              TextButton(
                onPressed: ref.read(backupRunProvider.notifier).clear,
                child: const Text('Done'),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: _Body(run: run, user: user, onDelete: _delete),
              ),
              _ActionBar(run: run, onPlan: _plan, onRun: _run),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _plan() async {
    final bool metered = await ref.read(connectivityServiceProvider).isMetered;
    if (!mounted) return;

    await ref.read(backupRunProvider.notifier).plan();

    // Said once, after the sizes are known, so it can be about a real number
    // rather than a hypothetical one.
    if (!mounted) return;
    final BackupRun run = ref.read(backupRunProvider);
    if (metered && run.plan.bytesToTransfer > 20 * 1024 * 1024) {
      AppFeedback.warning(
        context,
        'You are on a metered connection and this would move '
        '${run.plan.bytesToTransfer.asFileSize}.',
      );
    }
  }

  Future<void> _run() async {
    final BackupRun finished = await ref.read(backupRunProvider.notifier).run();
    if (!mounted || !finished.hasFinished) return;

    if (finished.summary.hasFailures) {
      AppFeedback.warning(context, finished.summary.describe());
    } else {
      AppFeedback.success(context, finished.summary.describe());
    }
  }

  Future<void> _delete() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Delete everything in the cloud?',
      message:
          'Every document this account has backed up is removed from cloud '
          'storage, and no other device will be able to restore from it. The '
          'documents on this device are not touched.',
      confirmLabel: 'Delete backup',
      isDestructive: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!confirmed || !mounted) return;

    final Result<void> result = await ref
        .read(backupRunProvider.notifier)
        .deleteBackup();
    if (!mounted) return;

    result.fold(
      onSuccess: (_) => AppFeedback.success(context, 'Backup deleted'),
      onFailure: (Failure failure) => AppFeedback.failure(context, failure),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.run, required this.user, required this.onDelete});

  final BackupRun run;
  final AppUser? user;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _AccountRow(user: user, run: run),

              if (run.failure != null) ...<Widget>[
                AppSpacing.vXl,
                ToolNotice(
                  icon: Icons.error_outline_rounded,
                  isWarning: true,
                  message: run.failure!.message,
                ),
              ],

              if (run.hasFinished) ...<Widget>[
                AppSpacing.vXl,
                BackupSummaryView(run: run),
              ] else if (run.hasPlan) ...<Widget>[
                AppSpacing.vXl,
                Text('What this will do', style: context.texts.titleSmall),
                AppSpacing.vSm,
                BackupPlanView(plan: run.plan),
              ],

              if (!run.isBusy) ...<Widget>[
                AppSpacing.vXl,
                Text('Direction', style: context.texts.titleSmall),
                AppSpacing.vSm,
                _DirectionPicker(run: run),
              ],

              AppSpacing.vXxl,
              Text('How this works', style: context.texts.titleSmall),
              AppSpacing.vSm,
              const ToolNotice(
                icon: Icons.fingerprint_rounded,
                message:
                    'Documents are matched by their contents, not by name or '
                    'folder. Two devices that call the same report different '
                    'things still agree it is one document, and no tool in this '
                    'app edits a file in place, so two copies can never hold '
                    'different bytes under one identity.',
              ),
              AppSpacing.vMd,
              const ToolNotice(
                icon: Icons.merge_rounded,
                message:
                    'Favourites, tags and reading position merge rather than '
                    'overwrite: a favourite anywhere is a favourite, tags '
                    'combine, and the furthest page read wins. The cost is that '
                    'un-favouriting and removing a tag stay on this device — '
                    'there is no way to tell those apart from a device that has '
                    'simply never heard of the change.',
              ),
              AppSpacing.vMd,
              const ToolNotice(
                icon: Icons.delete_outline_rounded,
                message:
                    'A pass never deletes anything, here or in the cloud. A '
                    'document missing from one device is far more often a '
                    'device that has not synced than a deliberate removal.',
              ),
              AppSpacing.vMd,
              ToolNotice(
                icon: Icons.straighten_rounded,
                message:
                    'Documents larger than '
                    '${AppConfig.backupMaxFileSizeBytes.asFileSize} are left '
                    'out and named, rather than quietly consuming the whole '
                    'allowance on one scan. Only PDFs are backed up — the '
                    'library can hold other things a tool produced, and those '
                    'are output rather than documents.',
              ),

              if (run.quota.itemCount > 0) ...<Widget>[
                AppSpacing.vXxl,
                OutlinedButton.icon(
                  onPressed: run.isBusy ? null : onDelete,
                  icon: const Icon(Icons.delete_forever_rounded),
                  label: const Text('Delete cloud backup'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.error,
                    side: BorderSide(
                      color: context.colors.error.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.user, required this.run});

  final AppUser? user;
  final BackupRun run;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 22,
            backgroundColor: context.colors.primary.withValues(alpha: 0.12),
            child: Icon(
              Icons.cloud_done_rounded,
              color: context.colors.primary,
            ),
          ),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  user?.label ?? 'Signed in',
                  style: context.texts.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  _detail,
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

  String get _detail {
    if (run.quota.itemCount > 0) {
      final String stored =
          '${run.quota.itemCount} '
          '${run.quota.itemCount == 1 ? 'document' : 'documents'} · '
          '${run.quota.usedBytes.asFileSize}';
      final DateTime? last = run.lastRunAt;
      return last == null ? stored : '$stored · ${last.asRelativeLabel}';
    }
    final DateTime? last = run.lastRunAt;
    return last == null
        ? 'Nothing backed up yet'
        : 'Last checked ${last.asRelativeLabel}';
  }
}

/// Which way a pass may move data.
///
/// Three options rather than a single "sync" button, because "back up only" is
/// what most people want most of the time — pulling forty documents onto a phone
/// without being asked is a surprise, not a feature.
class _DirectionPicker extends ConsumerWidget {
  const _DirectionPicker({required this.run});

  final BackupRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<BackupDirection>(
      showSelectedIcon: false,
      segments: <ButtonSegment<BackupDirection>>[
        for (final BackupDirection direction in BackupDirection.values)
          ButtonSegment<BackupDirection>(
            value: direction,
            label: Text(direction.label),
          ),
      ],
      selected: <BackupDirection>{run.direction},
      onSelectionChanged: (Set<BackupDirection> selection) =>
          ref.read(backupRunProvider.notifier).setDirection(selection.first),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({
    required this.run,
    required this.onPlan,
    required this.onRun,
  });

  final BackupRun run;
  final VoidCallback onPlan;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (run.isRunning) ...<Widget>[
                  LinearProgressIndicator(value: run.fraction),
                  AppSpacing.vSm,
                  Text(
                    run.describeProgress(),
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.vSm,
                  SecondaryButton(
                    label: 'Stop',
                    icon: Icons.stop_rounded,
                    onPressed: run.isStopping
                        ? null
                        : ref.read(backupRunProvider.notifier).requestStop,
                  ),
                ] else if (run.phase == BackupPhase.planning) ...<Widget>[
                  const PrimaryButton(
                    label: 'Working out what to do',
                    onPressed: null,
                    isLoading: true,
                    isEnabled: false,
                  ),
                ] else if (run.hasFinished) ...<Widget>[
                  PrimaryButton(
                    label: 'Check again',
                    icon: Icons.refresh_rounded,
                    onPressed: onPlan,
                  ),
                ] else if (run.hasPlan) ...<Widget>[
                  Text(
                    run.plan.describe(),
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.vSm,
                  PrimaryButton(
                    label: run.plan.isEmpty
                        ? 'Check again'
                        : 'Move ${run.plan.work.length} '
                              '${run.plan.work.length == 1 ? 'document' : 'documents'}',
                    icon: run.plan.isEmpty
                        ? Icons.refresh_rounded
                        : Icons.sync_rounded,
                    onPressed: run.plan.isEmpty ? onPlan : onRun,
                  ),
                ] else ...<Widget>[
                  PrimaryButton(
                    label: 'See what would happen',
                    icon: Icons.search_rounded,
                    onPressed: onPlan,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown for a guest or anonymous session.
///
/// Not an error and not a paywall: the session genuinely has nowhere durable to
/// sync to, and saying so before anything is uploaded is better than discovering
/// it on a new phone with nothing to restore.
class _NoDurableAccountScreen extends StatelessWidget {
  const _NoDurableAccountScreen({required this.tool, required this.user});

  final PdfTool tool;
  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.label)),
      body: EmptyStateView(
        icon: Icons.person_outline_rounded,
        title: 'Backup needs a lasting account',
        message:
            'You are signed in as ${user?.label ?? 'a guest'}. That session '
            'lives on this device only — it does not survive a reinstall, so a '
            'backup made against it could never be restored. Sign in with '
            'Google, Apple or an email address to turn backup on.',
        accent: tool.accent,
      ),
    );
  }
}

/// Shown when the build has no Firebase project.
class _UnavailableScreen extends StatelessWidget {
  const _UnavailableScreen({required this.tool});

  final PdfTool tool;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.label)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppSpacing.vXl,
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rXxl,
                        color: tool.accent.withValues(alpha: 0.12),
                      ),
                      child: Icon(
                        Icons.cloud_off_rounded,
                        size: 42,
                        color: tool.accent,
                      ),
                    ),
                  ),
                  AppSpacing.vXl,
                  Text(
                    'Not in this build',
                    style: context.texts.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  Text(
                    'Backup stores your documents in a Firebase project, and '
                    'this build has not been given one. Nothing is broken and '
                    'there is nothing to retry — the capability is simply not '
                    'part of this copy of the app.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.phone_android_rounded,
                    message:
                        'Your documents are on this device and stay there. '
                        'Every tool in the app works without an account; only '
                        'syncing between devices needs one.',
                  ),
                  AppSpacing.vMd,
                  const ToolNotice(
                    icon: Icons.settings_ethernet_rounded,
                    message:
                        'Running `flutterfire configure` and following '
                        'docs/firebase_setup.md turns this on, along with '
                        'accounts and Drive import, without another code '
                        'change.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
