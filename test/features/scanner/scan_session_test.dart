import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/scanner/domain/scan_session.dart';

ScannedPage page(String id, {ScanFilter filter = ScanFilter.original}) =>
    ScannedPage(id: id, originalPath: '/tmp/$id.jpg', filter: filter);

ScanSession sessionOf(List<String> ids) =>
    ScanSession(pages: ids.map(page).toList(growable: false));

List<String> idsOf(ScanSession session) =>
    session.pages.map((ScannedPage p) => p.id).toList();

void main() {
  group('ScanFilter', () {
    test('only the original filter leaves pixels alone', () {
      expect(ScanFilter.original.transformsPixels, isFalse);
      expect(ScanFilter.greyscale.transformsPixels, isTrue);
      expect(ScanFilter.document.transformsPixels, isTrue);
      expect(ScanFilter.mono.transformsPixels, isTrue);
    });
  });

  group('ScannedPage', () {
    test('shows the processed image once one exists', () {
      const ScannedPage original = ScannedPage(
        id: 'a',
        originalPath: '/tmp/a.jpg',
      );
      expect(original.displayPath, '/tmp/a.jpg');
      expect(
        original.copyWith(processedPath: '/tmp/a-mono.png').displayPath,
        '/tmp/a-mono.png',
      );
    });

    test('an unfiltered, unrotated page needs no render', () {
      expect(page('a').needsRender, isFalse);
      expect(page('a').isRendered, isTrue);
    });

    test('a filtered page is not rendered until it has an output', () {
      final ScannedPage filtered = page('a', filter: ScanFilter.mono);
      expect(filtered.needsRender, isTrue);
      expect(filtered.isRendered, isFalse);
      expect(filtered.copyWith(processedPath: '/tmp/a.png').isRendered, isTrue);
    });

    test('rotation alone forces a render, because it is baked into pixels', () {
      final ScannedPage turned = page('a').rotatedClockwise();
      expect(turned.quarterTurns, 1);
      expect(turned.needsRender, isTrue);
      expect(turned.isRendered, isFalse);
    });

    test('rotating discards the previous render', () {
      final ScannedPage rendered = page(
        'a',
        filter: ScanFilter.document,
      ).copyWith(processedPath: '/tmp/a-doc.jpg');

      expect(rendered.rotatedClockwise().processedPath, isNull);
      expect(rendered.rotatedAnticlockwise().processedPath, isNull);
    });

    test('four rotations return to square', () {
      ScannedPage p = page('a');
      for (int i = 0; i < 4; i++) {
        p = p.rotatedClockwise();
      }
      expect(p.quarterTurns, 0);
      expect(p.needsRender, isFalse);
    });

    test('rotating anticlockwise from zero wraps to three', () {
      expect(page('a').rotatedAnticlockwise().quarterTurns, 3);
    });
  });

  group('ScanSession editing', () {
    test('adding appends in capture order', () {
      final ScanSession session = ScanSession.empty
          .adding(<ScannedPage>[page('a'), page('b')])
          .adding(<ScannedPage>[page('c')]);
      expect(idsOf(session), <String>['a', 'b', 'c']);
    });

    test('moving places the page at the target index', () {
      final ScanSession session = sessionOf(<String>['a', 'b', 'c', 'd']);
      expect(idsOf(session.moving(0, 2)), <String>['b', 'c', 'a', 'd']);
      expect(idsOf(session.moving(3, 0)), <String>['d', 'a', 'b', 'c']);
      expect(idsOf(session.moving(1, 1)), <String>['a', 'b', 'c', 'd']);
    });

    test('moving is reversible', () {
      final ScanSession session = sessionOf(<String>['a', 'b', 'c']);
      expect(session.moving(0, 2).moving(2, 0), session);
    });

    test('removingAt drops exactly one page', () {
      expect(idsOf(sessionOf(<String>['a', 'b', 'c']).removingAt(1)), <String>[
        'a',
        'c',
      ]);
    });

    test('replacingAt swaps one page and leaves the order', () {
      final ScanSession session = sessionOf(<String>['a', 'b', 'c']);
      final ScanSession next = session.replacingAt(
        1,
        page('b', filter: ScanFilter.mono),
      );
      expect(idsOf(next), <String>['a', 'b', 'c']);
      expect(next.pages[1].filter, ScanFilter.mono);
    });

    test('applying a filter everywhere clears every stale render', () {
      final ScanSession session = ScanSession(
        pages: <ScannedPage>[
          page('a').copyWith(processedPath: '/tmp/a-old.jpg'),
          page('b'),
        ],
      );

      final ScanSession next = session.withFilterEverywhere(ScanFilter.mono);
      expect(
        next.pages.every((ScannedPage p) => p.filter == ScanFilter.mono),
        isTrue,
      );
      expect(
        next.pages.every((ScannedPage p) => p.processedPath == null),
        isTrue,
      );
    });
  });

  group('ScanSession readiness', () {
    test('an empty session is never ready', () {
      expect(ScanSession.empty.isReady, isFalse);
    });

    test('unfiltered pages are ready immediately', () {
      expect(sessionOf(<String>['a', 'b']).isReady, isTrue);
    });

    test('one unrendered page holds the whole session back', () {
      final ScanSession session = ScanSession(
        pages: <ScannedPage>[
          page('a'),
          page('b', filter: ScanFilter.document),
        ],
      );
      expect(session.isReady, isFalse);

      final ScanSession rendered = session.replacingAt(
        1,
        session.pages[1].copyWith(processedPath: '/tmp/b.jpg'),
      );
      expect(rendered.isReady, isTrue);
    });

    test('output paths follow page order and prefer the render', () {
      final ScanSession session = ScanSession(
        pages: <ScannedPage>[
          page('a').copyWith(processedPath: '/tmp/a-mono.png'),
          page('b'),
        ],
      );
      expect(session.outputPaths, <String>['/tmp/a-mono.png', '/tmp/b.jpg']);
    });
  });

  group('ScanSession naming', () {
    final DateTime when = DateTime(2026, 3, 7, 9, 5);

    test('falls back to a sortable dated name', () {
      expect(ScanSession.empty.resolvedName(when), 'Scan 2026-03-07 09.05');
    });

    test('uses the name the user typed', () {
      expect(
        const ScanSession(documentName: 'Lease').resolvedName(when),
        'Lease',
      );
    });

    test('treats a blank name as no name', () {
      expect(
        const ScanSession(documentName: '   ').resolvedName(when),
        'Scan 2026-03-07 09.05',
      );
    });
  });
}
