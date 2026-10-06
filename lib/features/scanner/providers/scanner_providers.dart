import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../data/document_scanner_service.dart';
import '../domain/scan_session.dart';

final Provider<DocumentScannerService> documentScannerServiceProvider =
    Provider<DocumentScannerService>(
      (Ref ref) => DocumentScannerService(ref.watch(fileSystemServiceProvider)),
      name: 'documentScannerService',
    );

/// What the review screen is doing, beyond holding pages.
@immutable
class ScanState {
  const ScanState({
    this.session = ScanSession.empty,
    this.rendering = const <String>{},
    this.failure,
  });

  final ScanSession session;

  /// Ids of pages whose filter is still being applied, so their tiles can show
  /// a spinner instead of a stale image.
  final Set<String> rendering;

  /// The last capture or render failure, cleared when the user acts again.
  final Failure? failure;

  bool get isRendering => rendering.isNotEmpty;

  bool get canSave => session.isReady && !isRendering;

  ScanState copyWith({
    ScanSession? session,
    Set<String>? rendering,
    Failure? failure,
    bool clearFailure = false,
  }) => ScanState(
    session: session ?? this.session,
    rendering: rendering ?? this.rendering,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Owns the scan session: capture, filter, rotate, reorder, discard.
///
/// Rendering is the interesting part. A filter change on a twenty-page session
/// is twenty isolate round trips, and the user must be able to keep reordering
/// and rotating while they run. So renders are fired per page, each one
/// reconciled back into the session *by page id* rather than by index — by the
/// time a render returns, the page it belongs to may have been dragged
/// somewhere else, or deleted.
class ScanController extends Notifier<ScanState> {
  @override
  ScanState build() => const ScanState();

  DocumentScannerService get _scanner =>
      ref.read(documentScannerServiceProvider);

  /// Opens the platform scanner and appends whatever comes back.
  ///
  /// Everything is funnelled into [ScanState.failure] rather than allowed to
  /// throw. This screen opens the camera the moment it mounts, so an
  /// unavailable scanner — no Play Services, a revoked permission, a device
  /// with no camera at all — would otherwise take down the first frame instead
  /// of showing the user what went wrong and offering the button again.
  Future<void> capture({CaptureSource source = CaptureSource.camera}) async {
    state = state.copyWith(clearFailure: true);

    final Result<List<ScannedPage>> result;
    try {
      result = await _scanner.capture(source: source);
    } catch (error, stackTrace) {
      AppLogger.error(
        'The document scanner could not start',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(failure: ErrorMapper.map(error, stackTrace));
      return;
    }

    final Failure? failure = result.failureOrNull;
    if (failure != null) {
      state = state.copyWith(failure: failure);
      return;
    }

    final List<ScannedPage> captured = result.valueOrNull ?? <ScannedPage>[];
    if (captured.isEmpty) return; // Backed out; nothing to say.

    state = state.copyWith(session: state.session.adding(captured));
  }

  void setName(String? name) => state = state.copyWith(
    session: state.session.copyWith(documentName: name),
  );

  void reorder(int from, int to) =>
      state = state.copyWith(session: state.session.moving(from, to));

  void removeAt(int index) {
    if (index < 0 || index >= state.session.length) return;
    final ScannedPage removed = state.session.pages[index];
    state = state.copyWith(session: state.session.removingAt(index));
    unawaited(_scanner.discard(ScanSession(pages: <ScannedPage>[removed])));
  }

  Future<void> rotate(int index, {required bool clockwise}) async {
    final ScannedPage? page = _pageAt(index);
    if (page == null) return;
    await _renderPage(
      clockwise ? page.rotatedClockwise() : page.rotatedAnticlockwise(),
    );
  }

  Future<void> applyFilter(int index, ScanFilter filter) async {
    final ScannedPage? page = _pageAt(index);
    if (page == null || page.filter == filter) return;
    await _renderPage(page.copyWith(filter: filter, clearProcessed: true));
  }

  /// Applies one filter to the whole session, rendering pages concurrently.
  Future<void> applyFilterToAll(ScanFilter filter) async {
    final List<ScannedPage> targets = state.session.pages
        .where((ScannedPage p) => p.filter != filter)
        .map(
          (ScannedPage p) => p.copyWith(filter: filter, clearProcessed: true),
        )
        .toList(growable: false);

    if (targets.isEmpty) return;

    // `compute` spawns an isolate per call, so a fifty-page session would spawn
    // fifty at once. Four at a time keeps every core busy without the spawn
    // storm, and the UI updates as each one lands.
    const int lanes = 4;
    for (int start = 0; start < targets.length; start += lanes) {
      final Iterable<ScannedPage> batch = targets.skip(start).take(lanes);
      await Future.wait(batch.map(_renderPage));
    }
  }

  /// Throws away the session and everything it wrote to disk.
  Future<void> discard() async {
    final ScanSession session = state.session;
    state = const ScanState();
    await _scanner.discard(session);
  }

  /// Forgets the session without deleting its files — used after a successful
  /// save, where the images have already been assembled into the PDF and the
  /// temp sweep will reclaim them.
  void reset() => state = const ScanState();

  ScannedPage? _pageAt(int index) => index < 0 || index >= state.session.length
      ? null
      : state.session.pages[index];

  /// Renders [page] and merges the result back by id.
  Future<void> _renderPage(ScannedPage page) async {
    // Show the pending state immediately so the tile does not display the old
    // filter's image while the new one renders.
    _replaceById(page);
    state = state.copyWith(
      rendering: <String>{...state.rendering, page.id},
      clearFailure: true,
    );

    final ScannedPage rendered = await _scanner.render(page);

    // The page may have been deleted while the isolate was working.
    final bool stillPresent = state.session.pages.any(
      (ScannedPage p) => p.id == page.id,
    );
    if (stillPresent) _replaceById(rendered);

    state = state.copyWith(
      rendering: <String>{...state.rendering}..remove(page.id),
    );
  }

  void _replaceById(ScannedPage page) {
    final int at = state.session.pages.indexWhere(
      (ScannedPage p) => p.id == page.id,
    );
    if (at < 0) return;
    state = state.copyWith(session: state.session.replacingAt(at, page));
  }
}

final NotifierProvider<ScanController, ScanState> scanControllerProvider =
    NotifierProvider<ScanController, ScanState>(
      ScanController.new,
      name: 'scanController',
    );
