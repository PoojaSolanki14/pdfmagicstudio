import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/constants/pdf_tool_catalog.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../premium/domain/entitlement.dart';
import '../../../premium/presentation/paywall_screen.dart';
import '../../../premium/providers/premium_providers.dart';
import '../../domain/pdf_operation.dart';
import '../../providers/pdf_operations_providers.dart';
import 'operation_result_sheet.dart';

/// The chrome shared by every PDF tool screen.
///
/// Three jobs, all of which every tool would otherwise reinvent:
///
///  * a consistent frame — title, source header, scrolling body, a docked
///    action bar that does not ride up over the keyboard;
///  * the progress overlay while a job runs, so no screen has to own a
///    `bool _isBusy`;
///  * reacting to the job finishing — the result sheet on success, a failure
///    snackbar otherwise. Getting that wrong in one tool out of seven is the
///    kind of inconsistency users read as bugginess.
///
/// Tools supply their own controls and decide when the primary action is
/// enabled. They do not touch [pdfJobProvider] except to start work.
class ToolScaffold extends ConsumerStatefulWidget {
  const ToolScaffold({
    required this.tool,
    required this.body,
    required this.actionLabel,
    required this.onAction,
    super.key,
    this.actionIcon,
    this.summary,
    this.appBarActions,
    this.secondaryAction,
    this.onResultDismissed,
    this.scrollable = true,
  });

  final PdfTool tool;

  /// The tool's own controls.
  final Widget body;

  final String actionLabel;
  final IconData? actionIcon;

  /// Null disables the action — which is how a tool says "not ready yet"
  /// without having to grey the button itself.
  final VoidCallback? onAction;

  /// One line above the action button: what is about to happen, or why it
  /// cannot. Users should never have to press a disabled button to find out.
  final String? summary;

  final List<Widget>? appBarActions;

  final Widget? secondaryAction;

  /// Invoked after the success sheet closes. Most tools reset their selection
  /// here; some pop back to where the user came from.
  final VoidCallback? onResultDismissed;

  /// False for tools that manage their own scrolling, such as a page grid that
  /// must fill the viewport.
  final bool scrollable;

  @override
  ConsumerState<ToolScaffold> createState() => _ToolScaffoldState();
}

class _ToolScaffoldState extends ConsumerState<ToolScaffold> {
  @override
  void initState() {
    super.initState();
    // A previous tool's result must not greet the user here. Deferred because
    // a provider cannot be written to during the first build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(pdfJobProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PdfJobState>(pdfJobProvider, (
      PdfJobState? previous,
      PdfJobState next,
    ) {
      switch (next) {
        case PdfJobSucceeded():
          _announceResult(next);
        case PdfJobFailed(:final failure):
          AppFeedback.failure(context, failure);
        case PdfJobIdle():
        case PdfJobRunning():
          break;
      }
    });

    final PdfJobState job = ref.watch(pdfJobProvider);
    final bool isRunning = job is PdfJobRunning;

    return PopScope<void>(
      // Leaving mid-job would orphan the isolate's output: it would still be
      // written and catalogued, but with no sheet to tell the user where.
      canPop: !isRunning,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop && isRunning) {
          AppFeedback.info(context, 'Working on it — this will not take long.');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.tool.label),
          actions: widget.appBarActions,
        ),
        body: LoadingOverlay(
          isVisible: isRunning,
          label: isRunning ? (job.progress.label ?? 'Working') : null,
          progress: isRunning ? job.progress.value : null,
          child: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: widget.scrollable
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.xxl,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: context.contentMaxWidth,
                              ),
                              child: widget.body,
                            ),
                          ),
                        )
                      : widget.body,
                ),
                _ActionBar(
                  label: widget.actionLabel,
                  icon: widget.actionIcon,
                  onAction: isRunning ? null : _guardedAction,
                  summary: widget.summary ?? _quotaSummary,
                  secondary: widget.secondaryAction,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The tool's action, with the daily allowance checked in front of it.
  ///
  /// Wrapped here rather than in each tool so the free-tier limit cannot be
  /// enforced in six screens and forgotten in a seventh. The paid-tool gate is
  /// not repeated — `ToolHostScreen` refuses those before this screen is ever
  /// built, so a tool that got this far is one the user is allowed to run.
  ///
  /// Null when the tool itself has nothing to do, so a disabled button stays
  /// disabled rather than becoming a paywall trigger.
  VoidCallback? get _guardedAction {
    final VoidCallback? action = widget.onAction;
    if (action == null) return null;

    return () async {
      final EntitlementBlock? block = ref
          .read(entitlementProvider.notifier)
          .blockFor();

      if (block == null) {
        action();
        return;
      }

      final bool wantsUpgrade = await UpgradeSheet.show(context, block);
      if (!wantsUpgrade || !mounted) return;
      await context.pushNamed(AppRoutes.premiumName);
    };
  }

  /// The allowance line above the button.
  ///
  /// Only on the free tier, only when it is nearly gone, and only when the tool
  /// has not written its own summary — the tool's own "3 pages will be removed"
  /// is more useful than a running count, right up until the count is about to
  /// stop them.
  String? get _quotaSummary {
    final int remaining = ref.watch(remainingOperationsProvider);
    if (ref.watch(isProProvider) || remaining > 2) return null;

    return remaining == 0
        ? "That is today's free operations used — they come back at midnight"
        : '$remaining free ${remaining == 1 ? 'operation' : 'operations'} left '
              'today';
  }

  Future<void> _announceResult(PdfJobSucceeded result) async {
    await OperationResultSheet.show(context, result);
    if (!mounted) return;
    ref.read(pdfJobProvider.notifier).reset();
    widget.onResultDismissed?.call();
  }
}

/// Docked action bar. Elevated with a top border rather than a shadow so it
/// stays legible against both a white body and a dark one.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.label,
    required this.icon,
    required this.onAction,
    required this.summary,
    required this.secondary,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onAction;
  final String? summary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (summary != null && !summary!.isBlank) ...<Widget>[
                  Text(
                    summary!,
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.vSm,
                ],
                PrimaryButton(
                  label: label,
                  icon: icon,
                  onPressed: onAction,
                  isEnabled: onAction != null,
                ),
                if (secondary != null) ...<Widget>[AppSpacing.vSm, secondary!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The document a tool is working on, shown at the top of its body.
class ToolSourceHeader extends StatelessWidget {
  const ToolSourceHeader({
    required this.source,
    super.key,
    this.onChange,
    this.trailing,
  });

  final SourceDocument source;

  /// Null hides the "Change" affordance, for tools reached with a document
  /// already chosen and no sensible way to swap it.
  final VoidCallback? onChange;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: AppRadii.rXs,
              color: context.colors.primary.withValues(alpha: 0.10),
            ),
            child: Icon(
              Icons.picture_as_pdf_rounded,
              size: 20,
              color: context.colors.primary,
            ),
          ),
          AppSpacing.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  source.displayName,
                  style: context.texts.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  '${source.pageCount} '
                  '${source.pageCount == 1 ? 'page' : 'pages'}'
                  '${source.sizeBytes > 0 ? ' · ${source.sizeBytes.asFileSize}' : ''}',
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
          if (onChange != null)
            TextButton(onPressed: onChange, child: const Text('Change')),
        ],
      ),
    );
  }
}

/// The "pick a document to begin" state every single-source tool opens on.
class ToolSourcePrompt extends StatelessWidget {
  const ToolSourcePrompt({
    required this.tool,
    required this.onChoose,
    super.key,
  });

  final PdfTool tool;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: tool.icon,
    title: tool.label,
    message: '${tool.description}. Choose a PDF to begin.',
    accent: tool.accent,
    actionLabel: 'Choose a document',
    onAction: onChoose,
  );
}
