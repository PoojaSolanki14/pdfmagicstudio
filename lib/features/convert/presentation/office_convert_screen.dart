import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/data/file_import_service.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/conversion.dart';
import '../providers/convert_providers.dart';
import 'widgets/choice_cards.dart';
import 'widgets/source_file_header.dart';

/// The four conversions that need the conversion service.
///
/// One screen for all of them, resolved from the route's tool id, because they
/// differ in exactly three respects — what they take, what they produce, and one
/// paragraph of explanation — and all three come off [OfficeConversion]. Four
/// near-identical screens would be four places to fix the same bug.
///
/// **This screen's real job is being honest about the network.** Every other tool
/// in this app runs on the device, which sets an expectation these four break. So
/// the screen says, before anything happens: the file leaves the device, here is
/// why it has to, and here is what you get back. And when the service is not
/// configured or not reachable, it says *that* rather than offering a button that
/// spends ten seconds failing.
class OfficeConvertScreen extends ConsumerStatefulWidget {
  const OfficeConvertScreen({
    required this.tool,
    required this.conversion,
    super.key,
  });

  final PdfTool tool;
  final OfficeConversion conversion;

  @override
  ConsumerState<OfficeConvertScreen> createState() =>
      _OfficeConvertScreenState();
}

class _OfficeConvertScreenState extends ConsumerState<OfficeConvertScreen>
    with
        SingleSourceToolState<OfficeConvertScreen>,
        SourceFileToolState<OfficeConvertScreen> {
  OfficeConversion get _conversion => widget.conversion;

  /// PDF inputs come through the library picker, which resolves a page count and
  /// handles an encrypted document. Office inputs cannot: the library holds PDFs
  /// and this app cannot read a page count out of a `.docx`.
  bool get _takesPdf => _conversion.takesPdf;

  @override
  PickerScope get pickerScope => PickerScope.documents;

  @override
  String? rejectionReasonFor(File file) {
    final String extension = p
        .extension(file.path)
        .replaceFirst('.', '')
        .toLowerCase();
    if (AppConstants.officeExtensions.contains(extension)) return null;

    return extension.isEmpty
        ? 'That file has no extension, so its type cannot be determined. This '
              'tool takes Word, Excel and PowerPoint files.'
        : '.$extension files are not Office documents. For a TXT, HTML or RTF '
              'file, use Text to PDF.';
  }

  @override
  void onSourceFileChanged(File? file) => setState(() {});

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {});

  /// The chosen input, whichever picker it came from.
  File? get _input => _takesPdf ? source?.file : sourceFile;

  bool get _hasInput => _input != null;

  /// A PDF this app has unlocked is still an encrypted file on disk, and the
  /// service would be handed ciphertext. Refused here with the fix named.
  bool get _isEncrypted => _takesPdf && (source?.password ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final bool isServiceConfigured = ref.watch(
      conversionServiceAvailableProvider,
    );
    final bool isOnline = ref.watch(isOnlineProvider);

    if (!isServiceConfigured) {
      return _UnavailableScreen(tool: widget.tool, conversion: _conversion);
    }

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Convert to ${_conversion.label}',
      actionIcon: Icons.cloud_upload_rounded,
      onAction: _hasInput && !_isEncrypted && isOnline ? _convert : null,
      summary: _summaryFor(isOnline: isOnline),
      onResultDismissed: () {},
      body: !_hasInput
          ? EmptyStateView(
              icon: widget.tool.icon,
              title: widget.tool.label,
              message:
                  '${widget.tool.description}. '
                  '${_takesPdf ? 'Choose a PDF' : 'Choose a Word, Excel or '
                            'PowerPoint file'} to begin.',
              accent: widget.tool.accent,
              actionLabel: _takesPdf ? 'Choose a document' : 'Choose a file',
              onAction: _takesPdf ? chooseSource : chooseSourceFile,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (_takesPdf)
                  ToolSourceHeader(source: source!, onChange: chooseSource)
                else
                  SourceFileHeader(
                    file: sourceFile!,
                    onChange: chooseSourceFile,
                  ),

                if (_isEncrypted) ...<Widget>[
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.lock_rounded,
                    isWarning: true,
                    message:
                        'This document is encrypted. Unlocking it here lets this '
                        'app read it, but the file on disk is still ciphertext '
                        'and the service would not be able to open it. Remove '
                        'the password with Unlock first.',
                  ),
                ],

                if (!isOnline) ...<Widget>[
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.wifi_off_rounded,
                    isWarning: true,
                    message:
                        'You are offline. This is one of the four tools that '
                        'cannot run on the device, so it needs a connection. '
                        'Everything else in the app still works.',
                  ),
                ],

                AppSpacing.vXl,
                Text('What you will get', style: context.texts.titleSmall),
                AppSpacing.vSm,
                ToolNotice(
                  icon: Icons.description_rounded,
                  message: _conversion.detail,
                ),

                AppSpacing.vXl,
                Text(
                  'This one leaves your device',
                  style: context.texts.titleSmall,
                ),
                AppSpacing.vSm,
                const ToolNotice(
                  icon: Icons.cloud_rounded,
                  message:
                      'Your file is uploaded, converted, and downloaded back. '
                      'It has to be: turning a page of positioned glyphs back '
                      'into an editable document is the reverse of rendering, '
                      'and the engines that do it well are too large to ship '
                      'inside a phone app. Every other tool here runs on this '
                      'device.',
                ),

                AppSpacing.vMd,
                const ToolNotice(
                  icon: Icons.timer_outlined,
                  message:
                      'A long document can take a couple of minutes. You can '
                      'leave this screen once it finishes, but not while it is '
                      'running — the result would have nowhere to land.',
                ),
              ],
            ),
    );
  }

  String _summaryFor({required bool isOnline}) {
    if (!_hasInput) {
      return _takesPdf
          ? 'Choose a PDF to convert'
          : 'Choose a Word, Excel or PowerPoint file';
    }
    if (_isEncrypted) return 'Remove the password first';
    if (!isOnline) return 'This conversion needs a connection';

    final SourceDocument? doc = source;
    if (_takesPdf && doc != null) {
      return '${doc.pageCount} ${doc.pageCount == 1 ? 'page' : 'pages'} → '
          '.${_conversion.outputExtension}';
    }
    return 'Converting to .${_conversion.outputExtension}';
  }

  Future<void> _convert() async {
    final File input = _input!;
    final OfficeConversion conversion = _conversion;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: conversion.toolId,
          // Only the PDF that Office-to-PDF produces belongs in the library. A
          // `.docx` is not a document this app can open or thumbnail, so it goes
          // to the output folder and the sheet hands it to the OS.
          saveToLibrary: conversion == OfficeConversion.officeToPdf,
          operation: (JobProgressCallback onProgress) => ref
              .read(conversionRepositoryProvider)
              .convertViaService(input, conversion, onProgress: onProgress),
        );
  }
}

/// Shown when the build has no conversion service configured.
///
/// A real screen rather than a disabled button, for the same reason the
/// in-development screen is one: the tool is not broken and the user has not done
/// anything wrong, so the honest thing is to say what the situation is and point
/// at what does work. It names the on-device alternatives, because in three of
/// four cases there is something genuinely useful nearby.
class _UnavailableScreen extends StatelessWidget {
  const _UnavailableScreen({required this.tool, required this.conversion});

  final PdfTool tool;
  final OfficeConversion conversion;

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
                    '${tool.label} runs on a conversion service, and this build '
                    'has not been given one to talk to. Nothing is broken and '
                    'there is nothing to retry — the capability is simply not '
                    'part of this copy of the app.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXl,
                  ToolNotice(
                    icon: Icons.phone_android_rounded,
                    message: _alternative,
                  ),
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.settings_ethernet_rounded,
                    message:
                        'A build can be pointed at a service with '
                        '--dart-define=CONVERSION_API_BASE_URL, and these four '
                        'tools light up without another code change.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The nearest thing that does work, per conversion. Not a consolation prize —
  /// for someone who wanted the text out of a PDF, PDF to Text is the better tool
  /// anyway, and they may not know it is there.
  String get _alternative => switch (conversion) {
    OfficeConversion.pdfToWord =>
      'If what you need is the words rather than an editable layout, PDF to '
          'Text runs on this device and gives you every one of them.',
    OfficeConversion.pdfToExcel =>
      'PDF to Text with "Keep the layout" runs on this device and preserves '
          'column alignment with spaces, which pastes into a spreadsheet '
          'reasonably well.',
    OfficeConversion.pdfToPowerpoint =>
      'PDF to Image runs on this device and exports one picture per page, which '
          'is what a converted deck largely consists of anyway.',
    OfficeConversion.officeToPdf =>
      'For a plain-text, HTML or RTF file, Text to PDF runs entirely on this '
          'device. Word, Excel and PowerPoint are the formats that need the '
          'service.',
  };
}
