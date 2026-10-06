import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/domain/library_file.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_task.dart';
import '../providers/ai_providers.dart';
import 'widgets/ai_message_bubble.dart';
import 'widgets/ai_notices.dart';

/// Ask questions about a document and get answers with their sources.
///
/// **Why this screen does not use `ToolScaffold`.** Every tool built on that
/// chrome has one outcome and a docked button that produces it. A conversation
/// has many outcomes and no end, the composer has to sit above the keyboard, and
/// the modal progress overlay would cover the very thing the user is watching
/// arrive. `BatchScreen` broke away for the same reason in Phase 7.
///
/// **The citations are the point.** An answer here is one tap from the page it
/// came from, because this app has a reader to open. That is what makes "chat
/// with a PDF" worth building in a PDF app rather than in a chat app — the user
/// can check the answer instead of trusting it.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen>
    with SingleSourceToolState<AiChatScreen> {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // A previous visit's thread must not greet the user here. Deferred because
    // a provider cannot be written to during the first build, and gated on
    // availability because the controller reads bootstrap-supplied services a
    // build without a gateway never resolves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(aiServiceAvailableProvider)) return;
      ref.read(aiChatProvider.notifier).setSource(null);
    });
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) {
    ref.read(aiChatProvider.notifier).setSource(source);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(aiServiceAvailableProvider)) {
      return AiUnavailableScreen(
        tool: widget.tool,
        alternative:
            'PDF to Text runs on this device and gives you every word of the '
            'document to search and read yourself. It answers no questions, but '
            'it needs no service and nothing leaves the phone.',
      );
    }

    final AiSessionState session = ref.watch(aiChatProvider);

    // Scrolls as the answer grows. Deferred a frame because the new text has
    // not been laid out yet when this runs, so `maxScrollExtent` is stale.
    ref.listen<AiSessionState>(aiChatProvider, (
      AiSessionState? previous,
      AiSessionState next,
    ) {
      if (next.conversation.messages.length !=
              (previous?.conversation.messages.length ?? 0) ||
          next.conversation.isBusy) {
        _scrollToEnd();
      }
    });

    return PopScope<void>(
      canPop: !session.isBusy,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop) {
          AppFeedback.info(
            context,
            'An answer is still arriving. Stop it first if you need to leave.',
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.tool.label),
          actions: <Widget>[
            if (hasSource && !session.isBusy)
              IconButton(
                tooltip: 'Change document',
                icon: const Icon(Icons.swap_horiz_rounded),
                onPressed: chooseSource,
              ),
            if (!session.conversation.isEmpty && !session.isBusy)
              TextButton(
                onPressed: ref.read(aiChatProvider.notifier).clearConversation,
                child: const Text('Clear'),
              ),
          ],
        ),
        body: SafeArea(child: _body(session)),
      ),
    );
  }

  Widget _body(AiSessionState session) {
    if (!hasSource) {
      return _Intro(tool: widget.tool, onChoose: chooseSource);
    }

    if (session.hasNoText) return AiNoTextView(tool: widget.tool);

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: ToolSourceHeader(source: source!, onChange: chooseSource),
        ),

        if (session.isPreparing)
          _PrepareBanner(
            label: session.prepareLabel ?? 'Reading the document',
            fraction: session.prepareFraction,
          ),

        if (session.failure != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ErrorStateView(
              failure: session.failure!,
              onRetry: () =>
                  unawaited(ref.read(aiChatProvider.notifier).prepare()),
              compact: true,
            ),
          ),

        Expanded(child: _thread(session)),
        _Composer(
          controller: _composer,
          isBusy: session.conversation.isBusy,
          onSend: _send,
          onStop: () => unawaited(ref.read(aiChatProvider.notifier).stop()),
        ),
      ],
    );
  }

  Widget _thread(AiSessionState session) {
    if (session.conversation.isEmpty) {
      return _Suggestions(onPick: _sendText);
    }

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      itemCount: session.conversation.messages.length,
      itemBuilder: (BuildContext context, int index) => AiMessageBubble(
        message: session.conversation.messages[index],
        onCitationTap: _openCitation,
      ),
    );
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final String question = _composer.text.trim();
    if (question.isEmpty) return;
    _composer.clear();
    await _sendText(question);
  }

  Future<void> _sendText(String question) =>
      ref.read(aiChatProvider.notifier).ask(question);

  /// Opens the reader at the cited page.
  ///
  /// Needs the library row rather than the picked document, because the viewer
  /// route is keyed on a library id. A document opened from outside the library
  /// has none, and the chip says so rather than doing nothing.
  Future<void> _openCitation(AiCitation citation) async {
    final SourceDocument? document = source;
    if (document == null) return;

    final int? fileId = await _libraryIdFor(document);
    if (!mounted) return;

    if (fileId == null) {
      AppFeedback.info(
        context,
        'That page is in a document that is not in your library, so there is '
        'nothing to open it in.',
      );
      return;
    }

    await context.pushNamed(
      AppRoutes.viewerName,
      pathParameters: <String, String>{'fileId': '$fileId'},
      queryParameters: <String, String>{'page': '${citation.pageIndex}'},
    );
  }

  Future<int?> _libraryIdFor(SourceDocument document) async {
    final LibraryFile? file =
        (await ref.read(libraryRepositoryProvider).byPath(document.path))
            .valueOrNull;
    return file?.id;
  }
}

/// The "choose a document to begin" state, with the network notice on it.
///
/// The notice belongs here rather than after a document is chosen: the decision
/// this screen asks the user to make is whether to send a document at all, and
/// it should be informed before they pick one, not after.
class _Intro extends StatelessWidget {
  const _Intro({required this.tool, required this.onChoose});

  final PdfTool tool;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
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
                  child: Icon(tool.icon, size: 42, color: tool.accent),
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
                AiTask.chat.detail,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),

              AppSpacing.vXl,
              const AiLimitationNotice(task: AiTask.chat),
              AppSpacing.vMd,
              const AiNetworkNotice(),

              AppSpacing.vXxl,
              PrimaryButton(
                label: 'Choose a document',
                icon: Icons.description_rounded,
                onPressed: onChoose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Openers for an empty thread.
///
/// Not decoration: the hardest part of a blank chat box is knowing what it is
/// for, and three concrete questions teach that faster than a paragraph.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onPick});

  final Future<void> Function(String question) onPick;

  static const List<String> _questions = <String>[
    'What is this document about?',
    'What are the key dates and deadlines?',
    'Are there any obligations or conditions I should know about?',
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppSpacing.vLg,
          Text(
            'Ask about this document',
            style: context.texts.titleSmall,
            textAlign: TextAlign.center,
          ),
          AppSpacing.vLg,
          for (final String question in _questions) ...<Widget>[
            OutlinedButton(
              onPressed: () => unawaited(onPick(question)),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(AppSpacing.lg),
              ),
              child: Text(question, textAlign: TextAlign.left),
            ),
            AppSpacing.vSm,
          ],
        ],
      ),
    );
  }
}

class _PrepareBanner extends StatelessWidget {
  const _PrepareBanner({required this.label, required this.fraction});

  final String label;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LinearProgressIndicator(
            value: fraction <= 0 ? null : fraction,
            borderRadius: AppRadii.rPill,
          ),
          AppSpacing.vXs,
          Text(
            label,
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.isBusy,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool isBusy;
  final Future<void> Function() onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !isBusy,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => unawaited(onSend()),
                decoration: const InputDecoration(
                  hintText: 'Ask about this document',
                  border: OutlineInputBorder(borderRadius: AppRadii.rLg),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                ),
              ),
            ),
            AppSpacing.hSm,
            IconButton.filled(
              onPressed: isBusy ? onStop : () => unawaited(onSend()),
              icon: Icon(
                isBusy ? Icons.stop_rounded : Icons.arrow_upward_rounded,
              ),
              tooltip: isBusy ? 'Stop' : 'Send',
            ),
          ],
        ),
      ),
    );
  }
}
