import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/build_phase.dart';
import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/state_views.dart';
import '../../annotations/presentation/annotate_screen.dart';
import '../../annotations/presentation/fill_forms_screen.dart';
import '../../annotations/presentation/page_editor_screen.dart';
import '../../cloud/presentation/cloud_backup_screen.dart';
import '../../cloud/presentation/cloud_import_screen.dart';
import '../../convert/domain/conversion.dart';
import '../../convert/presentation/extract_images_screen.dart';
import '../../convert/presentation/image_to_pdf_screen.dart';
import '../../convert/presentation/office_convert_screen.dart';
import '../../convert/presentation/pdf_to_image_screen.dart';
import '../../convert/presentation/pdf_to_text_screen.dart';
import '../../convert/presentation/text_to_pdf_screen.dart';
import '../../files/presentation/metadata_screen.dart';
import '../../intelligence/domain/ai_task.dart';
import '../../intelligence/presentation/ai_chat_screen.dart';
import '../../intelligence/presentation/ai_task_screen.dart';
import '../../ocr/presentation/ocr_screen.dart';
import '../../optimise/presentation/batch_screen.dart';
import '../../optimise/presentation/compress_screen.dart';
import '../../optimise/presentation/repair_screen.dart';
import '../../overlays/presentation/header_footer_screen.dart';
import '../../overlays/presentation/page_numbers_screen.dart';
import '../../overlays/presentation/watermark_screen.dart';
import '../../pdf_operations/presentation/crop_screen.dart';
import '../../pdf_operations/presentation/delete_pages_screen.dart';
import '../../pdf_operations/presentation/extract_pages_screen.dart';
import '../../pdf_operations/presentation/merge_screen.dart';
import '../../pdf_operations/presentation/organise_pages_screen.dart';
import '../../pdf_operations/presentation/rotate_screen.dart';
import '../../pdf_operations/presentation/split_screen.dart';
import '../../premium/domain/entitlement.dart';
import '../../premium/providers/premium_providers.dart';
import '../../scanner/presentation/scan_screen.dart';
import '../../security/presentation/permissions_screen.dart';
import '../../security/presentation/protect_screen.dart';
import '../../security/presentation/redact_screen.dart';
import '../../security/presentation/unlock_screen.dart';

/// Entry point for `/tool/:toolId`.
///
/// Resolves the id against the catalog and hands off to that tool's screen.
/// Because tools ship across several releases, this is also the single place
/// that decides what to show for a tool whose implementation has not landed —
/// rather than every unfinished feature inventing its own placeholder, or worse,
/// a route that silently 404s a shortcut the user tapped.
class ToolHostScreen extends ConsumerWidget {
  const ToolHostScreen({required this.toolId, super.key});

  final String toolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PdfTool? tool = PdfToolCatalog.byId(toolId);

    if (tool == null) return _UnknownTool(toolId: toolId);

    // The phase gate comes first, so a tool whose screen exists but whose phase
    // has not been declared shipped still shows the honest state.
    if (tool.availableFromPhase > BuildPhase.current) {
      return _ToolInDevelopment(tool: tool);
    }

    // Then the entitlement gate. Deliberately *before* the screen is built
    // rather than at the point the tool runs: a paid tool that lets the user
    // pick a document, set six options and press Go before saying it is paid
    // has wasted their time to make the same point.
    //
    // Only the tool-level block is checked here. Quota, size and batch limits
    // depend on what the user chooses inside the tool, so those are enforced
    // where the choice is made.
    if (tool.isPremium && !ref.watch(isProProvider)) {
      return _ToolLocked(tool: tool);
    }

    return _screenFor(tool) ?? _ToolInDevelopment(tool: tool);
  }

  /// The registry every phase adds to.
  ///
  /// A `switch` on the id rather than a builder field on `PdfTool`: the catalog
  /// is a pure data file with no Flutter imports beyond icons, and putting a
  /// widget factory in it would drag every tool's screen into the dependency
  /// graph of anything that reads the catalog — including the home grid.
  ///
  /// Returning null means "declared shipped, but no screen registered", which
  /// falls through to the in-development state rather than crashing. That can
  /// only happen if `BuildPhase.current` is bumped ahead of the work.
  static Widget? _screenFor(PdfTool tool) => switch (tool.id) {
    'merge' => MergeScreen(tool: tool),
    'split' => SplitScreen(tool: tool),
    'organise-pages' => OrganisePagesScreen(tool: tool),
    'delete-pages' => DeletePagesScreen(tool: tool),
    'extract-pages' => ExtractPagesScreen(tool: tool),
    'rotate' => RotateScreen(tool: tool),
    'crop' => CropScreen(tool: tool),
    'scan' => ScanScreen(tool: tool),
    'ocr' => OcrScreen(tool: tool),
    'annotate' => AnnotateScreen(tool: tool),
    'fill-forms' => FillFormsScreen(tool: tool),
    'draw' => PageEditorScreen(tool: tool, mode: EditorMode.draw),
    'add-text' => PageEditorScreen(tool: tool, mode: EditorMode.text),
    'sign' => PageEditorScreen(tool: tool, mode: EditorMode.sign),
    'protect' => ProtectScreen(tool: tool),
    'unlock' => UnlockScreen(tool: tool),
    'permissions' => PermissionsScreen(tool: tool),
    'redact' => RedactScreen(tool: tool),
    'watermark' => WatermarkScreen(tool: tool),
    'page-numbers' => PageNumbersScreen(tool: tool),
    'header-footer' => HeaderFooterScreen(tool: tool),
    'metadata' => MetadataScreen(tool: tool),
    'compress' => CompressScreen(tool: tool),
    'repair' => RepairScreen(tool: tool),
    'batch' => BatchScreen(tool: tool),
    'image-to-pdf' => ImageToPdfScreen(tool: tool),
    'pdf-to-image' => PdfToImageScreen(tool: tool),
    'pdf-to-text' => PdfToTextScreen(tool: tool),
    'text-to-pdf' => TextToPdfScreen(tool: tool),
    'extract-images' => ExtractImagesScreen(tool: tool),
    'cloud-import' => CloudImportScreen(tool: tool),
    'cloud-backup' => CloudBackupScreen(tool: tool),
    'ai-chat' => AiChatScreen(tool: tool),

    // Two families of tools resolve themselves from the id rather than being
    // listed case by case, so that adding a conversion or an AI task needs no
    // change here at all.
    _ => _officeScreenFor(tool) ?? _aiScreenFor(tool),
  };

  /// [OfficeConvertScreen] for one of the four Office conversions, or null.
  static Widget? _officeScreenFor(PdfTool tool) {
    final OfficeConversion? conversion = OfficeConversion.forToolId(tool.id);
    return conversion == null
        ? null
        : OfficeConvertScreen(tool: tool, conversion: conversion);
  }

  /// [AiTaskScreen] for one of the four non-conversational AI tools, or null.
  ///
  /// Chat is listed explicitly above rather than falling through here: it is the
  /// one AI tool that holds a conversation, and it has its own screen because a
  /// thread and a one-shot answer are not the same shape.
  static Widget? _aiScreenFor(PdfTool tool) {
    final AiTask? task = AiTask.forToolId(tool.id);
    if (task == null || task.isConversational) return null;
    return AiTaskScreen(tool: tool, task: task);
  }
}

/// Shown for a paid tool to a session that has not unlocked it.
///
/// A real screen rather than a greyed-out row on the grid. The tool exists, it
/// works, and the user can have it — hiding it would make the app look smaller
/// than it is, and disabling the row would leave them guessing why. It says what
/// the tool does, that it is part of Pro, and offers the one thing that changes
/// the situation: an account, in the builds that have them.
class _ToolLocked extends ConsumerWidget {
  const _ToolLocked({required this.tool});

  final PdfTool tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool comesWithAccount = ref.watch(proComesWithAccountProvider);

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
                      decoration: const BoxDecoration(
                        borderRadius: AppRadii.rXxl,
                        gradient: LinearGradient(
                          colors: AppColors.premiumGradient,
                        ),
                      ),
                      child: Icon(tool.icon, size: 42, color: Colors.white),
                    ),
                  ),
                  AppSpacing.vXl,
                  Text(
                    tool.label,
                    style: context.texts.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  Text(
                    tool.description,
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXl,
                  Text(
                    EntitlementBlock.paidTool.message(DateTime.now()),
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXxl,
                  GradientButton(
                    label: comesWithAccount
                        ? 'Unlock it with a free account'
                        : 'See what Pro includes',
                    icon: comesWithAccount
                        ? Icons.person_add_alt_1_rounded
                        : Icons.workspace_premium_rounded,
                    onPressed: () => context.pushNamed(AppRoutes.premiumName),
                  ),
                  AppSpacing.vSm,
                  TextButton(
                    onPressed: () => context.goNamed(AppRoutes.toolsName),
                    child: const Text('Browse the free tools'),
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

/// Shown for a tool whose implementation lands in a later phase.
///
/// This is a real screen with a real job: it tells the user what the tool will
/// do and when it arrives, and gives them somewhere to go. It is not a stub
/// standing in for missing logic — the logic simply is not part of this
/// release, and saying so is better than a dead button on the home grid.
class _ToolInDevelopment extends StatelessWidget {
  const _ToolInDevelopment({required this.tool});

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
                  AppSpacing.vXxl,
                  Center(
                    child: Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rXxl,
                        color: tool.accent.withValues(alpha: 0.12),
                      ),
                      child: Icon(tool.icon, size: 46, color: tool.accent),
                    ),
                  ).animate().scale(
                    begin: const Offset(0.85, 0.85),
                    end: const Offset(1, 1),
                    duration: AppMotion.slow,
                    curve: AppMotion.emphasised,
                  ),
                  AppSpacing.vXxl,
                  Text(
                    tool.label,
                    style: context.texts.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  Text(
                    tool.description,
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXxl,

                  _InfoRow(
                    icon: Icons.construction_rounded,
                    label: 'Status',
                    value:
                        'Ships in phase ${tool.availableFromPhase} of '
                        '${BuildPhase.total} — ${BuildPhase.nameOf(tool.availableFromPhase)}',
                  ),
                  _InfoRow(
                    icon: tool.category.icon,
                    label: 'Category',
                    value: tool.category.label,
                  ),
                  _InfoRow(
                    icon: tool.requiresNetwork
                        ? Icons.cloud_rounded
                        : Icons.phone_android_rounded,
                    label: 'Processing',
                    value: tool.requiresNetwork
                        ? 'Requires an internet connection'
                        : 'Runs entirely on this device',
                  ),
                  if (tool.isPremium)
                    const _InfoRow(
                      icon: Icons.workspace_premium_rounded,
                      label: 'Plan',
                      value: 'Included with Pro',
                    ),

                  AppSpacing.vXxl,
                  PrimaryButton(
                    label: 'Browse available tools',
                    onPressed: () => context.goNamed(AppRoutes.toolsName),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: AppRadii.rSm,
              color: context.colors.surfaceContainer,
            ),
            child: Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
          ),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: context.texts.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                AppSpacing.vXxs,
                Text(value, style: context.texts.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A deep link or shortcut pointing at a tool id that no longer exists.
class _UnknownTool extends StatelessWidget {
  const _UnknownTool({required this.toolId});

  final String toolId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tool not found')),
      body: EmptyStateView(
        icon: Icons.help_outline_rounded,
        title: 'That tool does not exist',
        message:
            'The link pointed at "$toolId", which is not a tool in this '
            'version of the app.',
        actionLabel: 'Browse tools',
        onAction: () => context.goNamed(AppRoutes.toolsName),
      ),
    );
  }
}
