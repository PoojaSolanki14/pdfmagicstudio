import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/pdf_tool_catalog.dart';
import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../convert/presentation/widgets/choice_cards.dart';
import '../../domain/ai_task.dart';

/// The paragraph every AI tool shows before it sends anything.
///
/// Said once per screen, in the same words each time, because it is the same
/// fact each time: this is the second group of tools in the app that leaves the
/// device, and a user whose expectation was set by twenty on-device tools is
/// owed the exception plainly rather than in a privacy policy.
class AiNetworkNotice extends StatelessWidget {
  const AiNetworkNotice({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      ToolNotice(
        icon: Icons.cloud_rounded,
        message:
            'This one leaves your device. The text of the document is sent to '
            'a service, which asks a model about it and sends the answer back. '
            'Every other tool in this app runs on this phone.',
      ),
      AppSpacing.vMd,
      ToolNotice(
        icon: Icons.picture_as_pdf_rounded,
        message:
            'The words go up; the PDF does not. The text is read out on this '
            'device first, so embedded images — a scanned signature, a photo in '
            'a report — never leave it.',
      ),
    ],
  );
}

/// The honest limit for one task.
class AiLimitationNotice extends StatelessWidget {
  const AiLimitationNotice({required this.task, super.key});

  final AiTask task;

  @override
  Widget build(BuildContext context) =>
      ToolNotice(icon: Icons.info_outline_rounded, message: task.limitation);
}

/// Shown when the document turned out to hold no text.
///
/// A first-class state rather than an error, because nothing went wrong: a scan
/// is a picture of words, the extractor did its job, and the answer is that
/// there is nothing here to ask about. Naming OCR turns a dead end into the next
/// step — the same move Phase 8's PDF to Text makes.
class AiNoTextView extends StatelessWidget {
  const AiNoTextView({required this.tool, super.key});

  final PdfTool tool;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: Icons.image_not_supported_outlined,
    title: 'There is no text in this document',
    message:
        'Its pages are images of words, which is what a scan or a photographed '
        'page is. Run OCR on it first and the words become real text these '
        'tools can read.',
    accent: tool.accent,
    actionLabel: 'Open OCR',
    onAction: () => context.pushReplacementNamed(
      AppRoutes.toolName,
      pathParameters: <String, String>{'toolId': 'ocr'},
    ),
  );
}

/// Shown when the build has no AI gateway configured.
///
/// A real screen rather than a disabled button, for the same reason the Office
/// conversions and the cloud tools show one: the tool is not broken and the user
/// has not done anything wrong, so the honest thing is to say what the situation
/// is and point at what does work.
class AiUnavailableScreen extends StatelessWidget {
  const AiUnavailableScreen({
    required this.tool,
    required this.alternative,
    super.key,
  });

  final PdfTool tool;

  /// The nearest thing that runs on this device. Not a consolation prize — for
  /// someone who wanted the words out of a PDF, PDF to Text is the better tool
  /// anyway, and they may not know it is there.
  final String alternative;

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
                    '${tool.label} runs on an AI service, and this build has '
                    'not been given one to talk to. Nothing is broken and there '
                    'is nothing to retry — the capability is simply not part of '
                    'this copy of the app.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXl,
                  ToolNotice(
                    icon: Icons.phone_android_rounded,
                    message: alternative,
                  ),
                  AppSpacing.vMd,
                  const ToolNotice(
                    icon: Icons.settings_ethernet_rounded,
                    message:
                        'A build can be pointed at a service with '
                        '--dart-define=AI_API_BASE_URL, and these five tools '
                        'light up without another code change. No model API key '
                        'ships in the app — the service holds it, which is why '
                        'there is a service at all.',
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
