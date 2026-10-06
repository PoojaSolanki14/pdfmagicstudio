import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../domain/compression.dart';
import '../domain/document_settings.dart';
import '../domain/page_layout.dart';
import '../domain/page_overlay.dart';
import '../domain/page_plan.dart';
import '../domain/page_selection.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../domain/redaction.dart';
import 'compression_engine.dart';
import 'document_engine.dart';
import 'overlay_engine.dart';
import 'page_compressor.dart';
import 'page_flattener.dart';
import 'pdf_engine.dart';
import 'redaction_engine.dart';
import 'repair_engine.dart';
import 'stamp_engine.dart';

/// Page operations backed by the Syncfusion PDF engine.
///
/// This class owns three things the engine deliberately does not: where output
/// goes, what it is called, and how an [EngineError] becomes a user-facing
/// [Failure]. Keeping those out of the isolate is what lets the entry points in
/// `pdf_engine.dart` stay pure functions over primitives.
class SyncfusionPdfOperationsRepository implements PdfOperationsRepository {
  SyncfusionPdfOperationsRepository(
    FileSystemService fileSystem, {
    PageFlattener? flattener,
    PageCompressor? compressor,
  }) : _fileSystem = fileSystem,
       _flattener = flattener ?? PageFlattener(fileSystem),
       _compressor = compressor ?? PageCompressor(fileSystem);

  final FileSystemService _fileSystem;

  /// Renders pages for redaction. Injectable because it is the one collaborator
  /// here that talks to a platform channel, and a test has no renderer.
  final PageFlattener _flattener;

  /// Renders and re-encodes pages for lossy compression. Injectable for the
  /// same reason, and separate from [_flattener] because the two have opposite
  /// budgets — a handful of pages kept as renders against every page turned
  /// straight into a JPEG. See `page_compressor.dart`.
  final PageCompressor _compressor;

  // -------------------------------------------------------------------------
  // Operations
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> merge(
    List<SourceDocument> sources, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    if (sources.length < 2) {
      return const FailureResult<OperationOutput>(
        ValidationFailure(message: 'Choose at least two documents to merge.'),
      );
    }

    final File target = _fileSystem.outputFile(
      outputName ?? _defaultMergeName(sources),
    );

    return _run<MergeRequest>(
      entryPoint: runMergeJob,
      request: MergeRequest(
        sourcePaths: sources.map((SourceDocument s) => s.path).toList(),
        passwords: sources.map((SourceDocument s) => s.password).toList(),
        outputPath: target.path,
      ),
      toolId: 'merge',
      sourceBytes: sources.fold(
        0,
        (int sum, SourceDocument s) => sum + s.sizeBytes,
      ),
      debugLabel: 'pdf-merge',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> split(
    SourceDocument source,
    SplitMode mode, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    final List<PageSelection> parts = mode.resolve(source.pageCount);
    if (parts.isEmpty) {
      return const FailureResult<OperationOutput>(
        ValidationFailure(
          message: 'That does not divide the document into anything.',
        ),
      );
    }
    if (parts.length == 1 && parts.first.length == source.pageCount) {
      return const FailureResult<OperationOutput>(
        ValidationFailure(
          message: 'That would produce one copy of the same document.',
        ),
      );
    }

    // Names are reserved up front rather than one at a time, so a part cannot
    // collide with a part written moments earlier in the same job.
    final String stem = outputName ?? source.displayName;
    final List<String> paths = <String>[];
    for (int i = 0; i < parts.length; i++) {
      paths.add(
        _fileSystem.outputFile('$stem — ${_partLabel(parts[i], i)}').path,
      );
    }

    return _run<SplitRequest>(
      entryPoint: runSplitJob,
      request: SplitRequest(
        sourcePath: source.path,
        outputPaths: paths,
        partIndices: parts
            .map((PageSelection s) => s.toIndices())
            .toList(growable: false),
        password: source.password,
      ),
      toolId: 'split',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-split',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> extractPages(
    SourceDocument source,
    PageSelection selection, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    if (selection.isEmpty) {
      return _validation('Choose at least one page to extract.');
    }
    return applyPlan(
      source,
      PagePlan.keeping(selection, pageCount: source.pageCount),
      outputName: outputName ?? '${source.displayName} — pages $selection',
      onProgress: onProgress,
      toolId: 'extract-pages',
    );
  }

  @override
  Future<Result<OperationOutput>> deletePages(
    SourceDocument source,
    PageSelection selection, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    if (selection.isEmpty) {
      return _validation('Choose at least one page to delete.');
    }
    if (selection.clampTo(source.pageCount).length >= source.pageCount) {
      return _validation('A document must keep at least one page.');
    }
    return applyPlan(
      source,
      PagePlan.dropping(selection, pageCount: source.pageCount),
      outputName: outputName ?? '${source.displayName} — trimmed',
      onProgress: onProgress,
      toolId: 'delete-pages',
    );
  }

  @override
  Future<Result<OperationOutput>> rotatePages(
    SourceDocument source,
    PageSelection selection,
    PageTurn turn, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    if (turn == PageTurn.none) {
      return _validation('Choose a rotation to apply.');
    }

    final PageSelection targets = selection.isEmpty
        ? PageSelection.everyPageOf(source.pageCount)
        : selection.clampTo(source.pageCount);
    if (targets.isEmpty) {
      return _validation('Choose at least one page to rotate.');
    }

    final PagePlan plan = PagePlan(
      List<PlannedPage>.unmodifiable(<PlannedPage>[
        for (int i = 0; i < source.pageCount; i++)
          PlannedPage(
            sourceIndex: i,
            turn: targets.containsIndex(i) ? turn : PageTurn.none,
          ),
      ]),
    );

    return applyPlan(
      source,
      plan,
      outputName: outputName ?? '${source.displayName} — rotated',
      onProgress: onProgress,
      toolId: 'rotate',
    );
  }

  @override
  Future<Result<OperationOutput>> applyPlan(
    SourceDocument source,
    PagePlan plan, {
    String? outputName,
    JobProgressCallback? onProgress,
    String toolId = 'organise-pages',
  }) {
    if (plan.isEmpty) {
      return _validation('A document must keep at least one page.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — organised',
    );

    return _run<PlanRequest>(
      entryPoint: runPlanJob,
      request: PlanRequest(
        sourcePath: source.path,
        outputPath: target.path,
        sourceIndices: plan.sourceIndices,
        quarterTurns: plan.quarterTurns,
        password: source.password,
      ),
      toolId: toolId,
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-plan',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> cropPages(
    SourceDocument source,
    PageSelection selection,
    CropInsets insets, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    if (insets.isEmpty) {
      return _validation('Drag the handles to choose what to keep.');
    }
    if (!insets.isValid) {
      return _validation('That crop would leave almost nothing of the page.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — cropped',
    );

    return _run<CropRequest>(
      entryPoint: runCropJob,
      request: CropRequest(
        sourcePath: source.path,
        outputPath: target.path,
        pageIndices: selection.clampTo(source.pageCount).toIndices(),
        left: insets.left,
        top: insets.top,
        right: insets.right,
        bottom: insets.bottom,
        password: source.password,
      ),
      toolId: 'crop',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-crop',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> imagesToPdf(
    List<String> imagePaths, {
    required String outputName,
    PageLayout layout = PageLayout.scan,
    String toolId = 'image-to-pdf',
    JobProgressCallback? onProgress,
  }) {
    if (imagePaths.isEmpty) {
      return _validation('There are no pages to save.');
    }

    final File target = _fileSystem.outputFile(outputName);

    return _run<ImagesToPdfRequest>(
      entryPoint: runImagesToPdfJob,
      request: ImagesToPdfRequest(
        imagePaths: imagePaths,
        outputPath: target.path,
        layout: layout,
      ),
      toolId: toolId,
      sourceBytes: _totalBytes(imagePaths),
      debugLabel: 'pdf-from-images',
      onProgress: onProgress,
    );
  }

  static int _totalBytes(List<String> paths) {
    int total = 0;
    for (final String path in paths) {
      final File file = File(path);
      if (file.existsSync()) total += file.lengthSync();
    }
    return total;
  }

  @override
  Future<Result<OperationOutput>> addTextLayer(
    SourceDocument source,
    List<TextLayerLine> lines, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    final List<TextLayerLine> usable = lines
        .where((TextLayerLine l) => l.isUsable)
        .toList(growable: false);

    if (usable.isEmpty) {
      return _validation('There is no recognised text to write.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — searchable',
    );

    return _run<TextLayerRequest>(
      entryPoint: runTextLayerJob,
      request: TextLayerRequest(
        sourcePath: source.path,
        outputPath: target.path,
        items: usable
            .map(
              (TextLayerLine l) => TextLayerItem(
                text: l.text,
                pageIndex: l.pageIndex,
                left: l.bounds.left,
                top: l.bounds.top,
                right: l.bounds.right,
                bottom: l.bounds.bottom,
              ),
            )
            .toList(growable: false),
        password: source.password,
      ),
      toolId: 'ocr',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-text-layer',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> stamp(
    SourceDocument source,
    List<StampMark> marks, {
    String? outputName,
    String toolId = 'draw',
    JobProgressCallback? onProgress,
  }) {
    final List<StampMark> usable = marks
        .where((StampMark m) => m.isUsable)
        .toList(growable: false);

    if (usable.isEmpty) {
      return _validation('There is nothing to add to the document.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — marked up',
    );

    return _run<StampRequest>(
      entryPoint: runStampJob,
      request: StampRequest(
        sourcePath: source.path,
        outputPath: target.path,
        items: usable.map(_toStampItem).toList(growable: false),
        password: source.password,
      ),
      toolId: toolId,
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-stamp',
      onProgress: onProgress,
    );
  }

  static StampItem _toStampItem(StampMark mark) => StampItem(
    kind: switch (mark.kind) {
      StampMarkKind.ink => StampKind.ink,
      StampMarkKind.line => StampKind.line,
      StampMarkKind.arrow => StampKind.arrow,
      StampMarkKind.rectangle => StampKind.rectangle,
      StampMarkKind.ellipse => StampKind.ellipse,
      StampMarkKind.text => StampKind.text,
      StampMarkKind.image => StampKind.image,
    },
    pageIndex: mark.pageIndex,
    colour: mark.colour,
    points: mark.points,
    rect: mark.rect,
    strokeWidth: mark.strokeWidth,
    fillColour: mark.fillColour,
    text: mark.text,
    fontSize: mark.fontSize,
    isBold: mark.isBold,
    isItalic: mark.isItalic,
    imagePath: mark.imagePath,
  );

  // -------------------------------------------------------------------------
  // Security
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> protect(
    SourceDocument source,
    DocumentProtection protection, {
    String? outputName,
    String toolId = 'protect',
    JobProgressCallback? onProgress,
  }) {
    final String? invalid = protection.validate();
    if (invalid != null) return _validation(invalid);

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — protected',
    );

    return _run<ProtectRequest>(
      entryPoint: runProtectJob,
      request: ProtectRequest(
        sourcePath: source.path,
        outputPath: target.path,
        openPassword: protection.openPassword,
        ownerPassword: protection.ownerPassword,
        cipher: _cipherFor(protection.strength),
        allowed: protection.allowed.map(_bitFor).toList(growable: false),
        password: source.password,
      ),
      toolId: toolId,
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-protect',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> removeProtection(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — unlocked',
    );

    return _run<ProtectRequest>(
      entryPoint: runProtectJob,
      request: ProtectRequest.remove(
        sourcePath: source.path,
        outputPath: target.path,
        password: source.password,
      ),
      toolId: 'unlock',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-unlock',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> updateProperties(
    SourceDocument source,
    DocumentProperties properties, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    final DocumentProperties clean = properties.trimmed();
    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — updated',
    );

    return _run<PropertiesRequest>(
      entryPoint: runPropertiesJob,
      request: PropertiesRequest(
        sourcePath: source.path,
        outputPath: target.path,
        title: clean.title,
        author: clean.author,
        subject: clean.subject,
        keywords: clean.keywords,
        password: source.password,
      ),
      toolId: 'metadata',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-properties',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> redact(
    SourceDocument source,
    RedactionPlan plan, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    if (plan.isEmpty) {
      return _validation('Drag a box over what should be removed.');
    }

    // Rendering has to happen here rather than in the isolate: the rasteriser
    // is a platform channel. It is also the slow half on a long document, so it
    // reports progress into the same bar the engine will continue.
    final FlattenResult flattened = await _flattener.render(
      source.file,
      pageIndices: plan.pageIndices,
      onProgress: onProgress,
    );

    try {
      if (!flattened.isComplete) {
        AppLogger.warn(
          'Redaction rendered ${flattened.pages.length} of '
          '${flattened.requested} pages',
        );
        return const FailureResult<OperationOutput>(
          PdfFailure(
            message:
                'Some of those pages could not be rebuilt, so nothing was '
                'removed. A locked or damaged document cannot be redacted.',
          ),
        );
      }

      final File target = _fileSystem.outputFile(
        outputName ?? '${source.displayName} — redacted',
      );

      return await _run<RedactRequest>(
        entryPoint: runRedactJob,
        request: RedactRequest(
          sourcePath: source.path,
          outputPath: target.path,
          password: source.password,
          pages: flattened.pages
              .map(
                (FlattenedPage page) => RedactedPage(
                  pageIndex: page.pageIndex,
                  imagePath: page.path,
                  areas: plan
                      .onPage(page.pageIndex)
                      .map((RedactionArea a) => a.bounds)
                      .toList(growable: false),
                ),
              )
              .toList(growable: false),
        ),
        toolId: 'redact',
        sourceBytes: source.sizeBytes,
        debugLabel: 'pdf-redact',
        onProgress: onProgress,
      );
    } finally {
      // The renders are the original, unredacted pixels. Leaving them in the
      // cache directory would undo the point of the tool.
      await _fileSystem.deleteQuietly(flattened.scratch);
    }
  }

  // -------------------------------------------------------------------------
  // Optimise
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> compress(
    SourceDocument source,
    CompressionSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    // The rasterisers take bytes and no password, so an encrypted document
    // cannot be rendered even by someone who has already unlocked it. Saying so
    // before any work starts — and naming the tool that fixes it — beats
    // rendering forty pages and then failing.
    if (settings.isLossy && (source.password ?? '').isNotEmpty) {
      return _validation(
        'A password-protected document cannot be rebuilt this way. Remove the '
        'password with Unlock first, or choose the lossless level.',
      );
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — compressed',
    );

    if (!settings.isLossy) {
      return _run<CompressRequest>(
        entryPoint: runCompressJob,
        request: CompressRequest(
          sourcePath: source.path,
          outputPath: target.path,
          pages: const <EncodedPage>[],
          stripMetadata: settings.stripMetadata,
          password: source.password,
        ),
        toolId: 'compress',
        sourceBytes: source.sizeBytes,
        debugLabel: 'pdf-compress',
        onProgress: onProgress,
      );
    }

    // Rendering is a platform channel, so it happens here rather than in the
    // isolate — the same division redaction works under, and the slow half of
    // the job either way.
    final CompressionRender rendered = await _compressor.render(
      source.file,
      pageCount: source.pageCount,
      settings: settings,
      onProgress: onProgress,
    );

    try {
      if (!rendered.isComplete) {
        AppLogger.warn(
          'Compression rendered ${rendered.pages.length} of '
          '${rendered.requested} pages',
        );
        return const FailureResult<OperationOutput>(
          PdfFailure(
            message:
                'Some of those pages could not be rebuilt, so nothing was '
                'written. Try the lossless level, which does not need to '
                'redraw the document.',
          ),
        );
      }

      return await _run<CompressRequest>(
        entryPoint: runCompressJob,
        request: CompressRequest(
          sourcePath: source.path,
          outputPath: target.path,
          pages: rendered.pages
              .map(
                (CompressedPage page) => EncodedPage(
                  pageIndex: page.pageIndex,
                  imagePath: page.path,
                ),
              )
              .toList(growable: false),
          stripMetadata: settings.stripMetadata,
          password: source.password,
        ),
        toolId: 'compress',
        sourceBytes: source.sizeBytes,
        debugLabel: 'pdf-compress',
        onProgress: onProgress,
      );
    } finally {
      await _fileSystem.deleteQuietly(rendered.scratch);
    }
  }

  @override
  Future<Result<OperationOutput>> repair(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — repaired',
    );

    return _run<RepairRequest>(
      entryPoint: runRepairJob,
      request: RepairRequest(
        sourcePath: source.path,
        outputPath: target.path,
        password: source.password,
      ),
      toolId: 'repair',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-repair',
      onProgress: onProgress,
      noteFor: _recoveryNote,
    );
  }

  /// What a repair has to admit to, when it had to leave pages behind.
  ///
  /// Null on a clean recovery: a note that says "nothing went wrong" is noise,
  /// and one that appears every time stops being read by the time it matters.
  static String? _recoveryNote(EngineOutcome outcome) {
    if (outcome.skippedPages <= 0) return null;
    final int lost = outcome.skippedPages;
    final int kept = outcome.pageCount;
    return '$kept of ${kept + lost} pages were recovered. '
        '$lost ${lost == 1 ? 'page was' : 'pages were'} too damaged to read '
        'and ${lost == 1 ? 'is' : 'are'} not in this copy.';
  }

  // -------------------------------------------------------------------------
  // Overlays
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> addWatermark(
    SourceDocument source,
    Watermark watermark, {
    PageSelection selection = PageSelection.empty,
    String? outputName,
    JobProgressCallback? onProgress,
  }) {
    if (!watermark.isUsable) {
      return _validation('Type some text, or choose an image to stamp.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — watermarked',
    );

    return _run<WatermarkRequest>(
      entryPoint: runWatermarkJob,
      request: WatermarkRequest(
        sourcePath: source.path,
        outputPath: target.path,
        watermark: watermark,
        pageIndices: selection.clampTo(source.pageCount).toIndices(),
        password: source.password,
      ),
      toolId: 'watermark',
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-watermark',
      onProgress: onProgress,
    );
  }

  @override
  Future<Result<OperationOutput>> addRunningText(
    SourceDocument source,
    RunningTextSpec spec, {
    PageSelection selection = PageSelection.empty,
    String? outputName,
    String toolId = 'header-footer',
    JobProgressCallback? onProgress,
  }) {
    if (!spec.isUsable) {
      return _validation('Type something for the header or the footer.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? '${source.displayName} — $toolId',
    );

    return _run<RunningTextRequest>(
      entryPoint: runRunningTextJob,
      request: RunningTextRequest(
        sourcePath: source.path,
        outputPath: target.path,
        spec: _resolveStaticTokens(spec, source),
        pageIndices: selection.clampTo(source.pageCount).toIndices(),
        password: source.password,
      ),
      toolId: toolId,
      sourceBytes: source.sizeBytes,
      debugLabel: 'pdf-running-text',
      onProgress: onProgress,
    );
  }

  /// Substitutes the tokens the engine cannot answer.
  ///
  /// `{date}` needs today's date and `{title}` and `{name}` need the document,
  /// none of which belongs in an isolate that is meant to be a pure function of
  /// its argument. What crosses the port still carries `{n}` and `{total}`,
  /// which only the page loop can resolve.
  static RunningTextSpec _resolveStaticTokens(
    RunningTextSpec spec,
    SourceDocument source,
  ) {
    String slot(String text) => OverlayToken.resolveStatic(
      text,
      date: OverlayToken.formatDate(DateTime.now()),
      title: source.displayName,
      fileName: p.basename(source.path),
    );

    TextBand band(TextBand original) => TextBand(
      left: slot(original.left),
      centre: slot(original.centre),
      right: slot(original.right),
    );

    return spec.copyWith(header: band(spec.header), footer: band(spec.footer));
  }

  static EncryptionCipher _cipherFor(EncryptionStrength strength) =>
      switch (strength) {
        EncryptionStrength.aes256 => EncryptionCipher.aes256,
        EncryptionStrength.aes128 => EncryptionCipher.aes128,
        EncryptionStrength.rc4x128 => EncryptionCipher.rc4x128,
      };

  static PermissionBit _bitFor(DocumentPermission permission) =>
      switch (permission) {
        DocumentPermission.printing => PermissionBit.printing,
        DocumentPermission.highQualityPrinting =>
          PermissionBit.highQualityPrinting,
        DocumentPermission.copying => PermissionBit.copying,
        DocumentPermission.contentEditing => PermissionBit.contentEditing,
        DocumentPermission.annotating => PermissionBit.annotating,
        DocumentPermission.formFilling => PermissionBit.formFilling,
        DocumentPermission.assembling => PermissionBit.assembling,
        DocumentPermission.accessibility => PermissionBit.accessibility,
      };

  @override
  Future<Result<int>> pageCountOf(String path, {String? password}) =>
      guardAsync<int>(
        () => compute(
          readPageCount,
          InspectRequest(path, password),
          debugLabel: 'pdf-page-count',
        ),
      );

  // -------------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------------

  /// Runs an engine entry point and turns its outcome into a [Result].
  ///
  /// One place to do this means every operation reports progress the same way,
  /// maps errors the same way, and cannot accidentally return success with no
  /// files on disk.
  Future<Result<OperationOutput>> _run<A>({
    required EngineOutcome Function(IsolateJob<A> job) entryPoint,
    required A request,
    required String toolId,
    required int sourceBytes,
    required String debugLabel,
    JobProgressCallback? onProgress,
    String? Function(EngineOutcome outcome)? noteFor,
  }) async {
    final Result<EngineOutcome> result =
        await IsolateRunner.runWithProgress<A, EngineOutcome>(
          entryPoint,
          request,
          onProgress: onProgress,
          debugLabel: debugLabel,
        );

    return result.fold(
      onSuccess: (EngineOutcome outcome) {
        if (outcome.isFailure) {
          AppLogger.warn(
            '$debugLabel failed: ${outcome.error} (${outcome.detail ?? '—'})',
          );
          return Result<OperationOutput>.failure(_failureFor(outcome.error!));
        }

        final List<File> files = outcome.outputPaths
            .map(File.new)
            .where((File f) => f.existsSync())
            .toList(growable: false);

        if (files.isEmpty) {
          return const FailureResult<OperationOutput>(
            PdfFailure(message: 'The operation produced no output.'),
          );
        }

        return Result<OperationOutput>.success(
          OperationOutput(
            files: files,
            toolId: toolId,
            pageCount: outcome.pageCount == 0 ? null : outcome.pageCount,
            sourceBytes: sourceBytes,
            note: noteFor?.call(outcome),
          ),
        );
      },
      onFailure: Result<OperationOutput>.failure,
    );
  }

  Future<Result<OperationOutput>> _validation(String message) async =>
      FailureResult<OperationOutput>(ValidationFailure(message: message));

  static Failure _failureFor(EngineError error) => switch (error) {
    EngineError.passwordRequired => const PdfPasswordFailure(
      message: 'That document is password protected. Unlock it first.',
    ),
    EngineError.corruptDocument => const PdfFailure(
      message: 'That document could not be read. It may be damaged.',
    ),
    EngineError.sourceMissing => const StorageFailure(
      message: 'That file is no longer where the app expected it.',
    ),
    EngineError.emptyResult => const ValidationFailure(
      message: 'That would leave nothing to save.',
    ),
    EngineError.writeFailed => const StorageFailure(
      message: 'The result could not be saved. Check your free space.',
    ),
    // Not a fault, and worded as an answer rather than an apology: the tool
    // looked, and there was nothing to take off this document.
    EngineError.nothingGained => const ValidationFailure(
      message:
          'This document is already about as small as it gets — the result '
          'would not have been smaller, so nothing was saved.',
    ),
    EngineError.unknown => const PdfFailure(),
  };

  /// `"Report + 2 more"` — long enough to identify, short enough for a tile.
  static String _defaultMergeName(List<SourceDocument> sources) {
    final String first = sources.first.displayName;
    final int rest = sources.length - 1;
    return rest == 1 ? '$first + 1 more' : '$first + $rest more';
  }

  /// The suffix that tells one split part from another.
  ///
  /// Named after the pages it holds rather than its ordinal, because "Report —
  /// pages 4-7" is findable in a file list six months later and "Report — 2" is
  /// not. Falls back to the ordinal when the range would be unwieldy.
  static String _partLabel(PageSelection part, int index) {
    if (part.spans.length == 1) {
      final PageSpan span = part.spans.first;
      return span.isSingle
          ? 'page ${span.start}'
          : 'pages ${span.start}-${span.end}';
    }
    return 'part ${index + 1}';
  }
}

/// Derives a [SourceDocument] name from a path, for files picked outside the
/// library. Kept here so the naming rule lives next to the one that uses it.
String sourceNameFromPath(String path) => p.basenameWithoutExtension(path);
