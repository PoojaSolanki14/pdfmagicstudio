import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/database/entities/cloud_cache_entity.dart';
import 'package:pdf_magic_studio/features/cloud/domain/cloud_browser_state.dart';
import 'package:pdf_magic_studio/features/cloud/domain/cloud_entry.dart';

CloudEntry entry({
  String id = 'id-1',
  String name = 'Report.pdf',
  bool isFolder = false,
  String? mimeType,
  int size = 0,
  CloudSyncState syncState = CloudSyncState.remoteOnly,
  String? localPath,
}) => CloudEntry(
  provider: CloudProvider.googleDrive,
  remoteId: id,
  name: name,
  isFolder: isFolder,
  mimeType: mimeType,
  sizeBytes: size,
  syncState: syncState,
  localPath: localPath,
  exportsAsPdf: CloudEntry.exportableGoogleMimeTypes.contains(mimeType),
);

void main() {
  group('CloudEntry importability', () {
    test('a PDF is importable', () {
      expect(entry().isImportable, isTrue);
      expect(entry().isPdf, isTrue);
    });

    test('an image and an Office file are importable', () {
      expect(entry(name: 'scan.JPG').isImportable, isTrue);
      expect(entry(name: 'notes.docx').isImportable, isTrue);
    });

    test('a format no tool accepts is not importable', () {
      expect(entry(name: 'archive.zip').isImportable, isFalse);
      expect(entry(name: 'nameless').isImportable, isFalse);
    });

    test('a folder is navigable rather than importable', () {
      expect(entry(isFolder: true, name: 'Work').isImportable, isFalse);
      expect(entry(isFolder: true, name: 'Work').extension, isEmpty);
    });
  });

  group('CloudEntry Google-native documents', () {
    // Drive can render these as PDF, so they are worth offering even though
    // there are no bytes to download.
    test('a Doc, Sheet, Slide and Drawing export as PDF', () {
      for (final String mime in <String>[
        'application/vnd.google-apps.document',
        'application/vnd.google-apps.spreadsheet',
        'application/vnd.google-apps.presentation',
        'application/vnd.google-apps.drawing',
      ]) {
        final CloudEntry file = entry(name: 'Minutes', mimeType: mime);
        expect(file.exportsAsPdf, isTrue, reason: mime);
        expect(file.isImportable, isTrue, reason: mime);
        expect(file.importedExtension, 'pdf', reason: mime);
      }
    });

    // The list is deliberately closed rather than "anything under
    // vnd.google-apps". A Form, a Site and a shortcut share that prefix and
    // none has a printable rendering — offering one would be a button that
    // fails.
    test('a Form, a Site and a shortcut do not', () {
      for (final String mime in <String>[
        'application/vnd.google-apps.form',
        'application/vnd.google-apps.site',
        'application/vnd.google-apps.script',
        'application/vnd.google-apps.shortcut',
      ]) {
        final CloudEntry file = entry(name: 'Thing', mimeType: mime);
        expect(file.exportsAsPdf, isFalse, reason: mime);
        expect(file.isImportable, isFalse, reason: mime);
      }
    });

    test('an extensionless native document gains .pdf on import', () {
      final CloudEntry doc = entry(
        name: 'Minutes',
        mimeType: 'application/vnd.google-apps.document',
      );
      expect(doc.importedFileName, 'Minutes.pdf');
    });

    test('a native document already named .pdf is not doubled', () {
      final CloudEntry doc = entry(
        name: 'Minutes.pdf',
        mimeType: 'application/vnd.google-apps.document',
      );
      expect(doc.importedFileName, 'Minutes.pdf');
    });

    test('an ordinary file keeps its own name', () {
      expect(entry(name: 'Report.pdf').importedFileName, 'Report.pdf');
    });
  });

  group('CloudEntry size and cache state', () {
    // Zero is "the provider did not say", which is not the same as an empty
    // file — printing "0 B" for a Google Doc would be wrong rather than terse.
    test('an unknown size is not reported as a size', () {
      expect(entry().hasKnownSize, isFalse);
      expect(entry(size: 500).hasKnownSize, isTrue);
      expect(entry(isFolder: true, size: 500).hasKnownSize, isFalse);
    });

    test('cached needs both the state and a path', () {
      expect(
        entry(syncState: CloudSyncState.cached, localPath: '/a.pdf').isCached,
        isTrue,
      );
      expect(entry(syncState: CloudSyncState.cached).isCached, isFalse);
      expect(entry(localPath: '/a.pdf').isCached, isFalse);
    });
  });

  group('CloudListing', () {
    test('sorts folders first, then names case-insensitively', () {
      final List<CloudEntry> sorted = CloudListing.sorted(<CloudEntry>[
        entry(id: '1', name: 'zeta.pdf'),
        entry(id: '2', name: 'Beta', isFolder: true),
        entry(id: '3', name: 'alpha.pdf'),
        entry(id: '4', name: 'alpha', isFolder: true),
      ]);

      expect(sorted.map((CloudEntry e) => e.name), <String>[
        'alpha',
        'Beta',
        'alpha.pdf',
        'zeta.pdf',
      ]);
    });

    test('followedBy appends and takes the newer continuation token', () {
      const CloudListing first = CloudListing(
        entries: <CloudEntry>[],
        nextPageToken: 'page-2',
      );
      final CloudListing second = CloudListing(entries: <CloudEntry>[entry()]);

      final CloudListing merged = first.followedBy(second);
      expect(merged.entries, hasLength(1));
      expect(merged.hasMore, isFalse);
    });

    // A page from the network folded onto a page from disk is no longer a
    // cached listing, and the banner saying so must go.
    test('a merged listing is only cached if both halves were', () {
      const CloudListing cached = CloudListing(
        entries: <CloudEntry>[],
        isFromCache: true,
      );
      const CloudListing live = CloudListing(entries: <CloudEntry>[]);

      expect(cached.followedBy(cached).isFromCache, isTrue);
      expect(cached.followedBy(live).isFromCache, isFalse);
    });

    test('an empty token means there is no more', () {
      const CloudListing listing = CloudListing(
        entries: <CloudEntry>[],
        nextPageToken: '',
      );
      expect(listing.hasMore, isFalse);
    });
  });

  group('CloudProviderInfo', () {
    test('every persisted provider has a descriptor', () {
      for (final CloudProvider provider in CloudProvider.values) {
        expect(CloudProviderInfo.of(provider).provider, provider);
      }
    });

    // iCloud is not a gap credentials would close, so it must never claim a
    // define would light it up.
    test('iCloud names no configuration key', () {
      expect(CloudProviderInfo.iCloud.configurationKey, isNull);
      expect(CloudProviderInfo.iCloud.isConfigured, isFalse);
    });

    test('every other provider names what would configure it', () {
      for (final CloudProviderInfo info in CloudProviderInfo.values) {
        if (info == CloudProviderInfo.iCloud) continue;
        expect(info.configurationKey, isNotNull, reason: info.label);
      }
    });
  });

  group('CloudBrowserState navigation', () {
    const CloudBrowserState root = CloudBrowserState(
      provider: CloudProvider.googleDrive,
    );

    test('opens at the root with no folder id', () {
      expect(root.isAtRoot, isTrue);
      expect(root.folderId, isNull);
    });

    test('entering a folder pushes a crumb', () {
      final List<CloudCrumb> path = root.pathInto(
        entry(id: 'f1', name: 'Work', isFolder: true),
      );

      expect(path, hasLength(2));
      expect(path.last.remoteId, 'f1');
      expect(path.last.name, 'Work');
    });

    test('a breadcrumb tap truncates the path', () {
      final CloudBrowserState nested = root.copyWith(
        path: root.pathInto(entry(id: 'f1', name: 'Work', isFolder: true)),
      );
      final CloudBrowserState deeper = nested.copyWith(
        path: nested.pathInto(entry(id: 'f2', name: 'Tax', isFolder: true)),
      );

      expect(deeper.pathUpTo(0), hasLength(1));
      expect(deeper.pathUpTo(1).last.remoteId, 'f1');
    });

    // Clamped rather than allowed to produce an empty path: a browser with no
    // crumbs has no folder to list and would render a blank screen.
    test('truncating below the root is refused', () {
      expect(root.pathUpTo(-5), hasLength(1));
      expect(root.pathUpTo(99), hasLength(1));
    });

    test('import progress is a fraction, and unknown stays unknown', () {
      final CloudEntry file = entry();
      final CloudBrowserState state = root.copyWith(
        importing: <String, double>{file.remoteId: -1},
      );

      expect(state.isImporting(file), isTrue);
      expect(state.importProgressOf(file), isNull);
      expect(
        root
            .copyWith(importing: <String, double>{file.remoteId: 0.5})
            .importProgressOf(file),
        0.5,
      );
    });

    // A file imported on a previous visit is known through the cache row; one
    // imported a moment ago is known through the session set, because the cache
    // write is asynchronous and a tick appearing two seconds late reads as a bug.
    test('imported covers both this visit and a cached earlier one', () {
      final CloudEntry fresh = entry(id: 'a');
      final CloudEntry old = entry(
        id: 'b',
        syncState: CloudSyncState.cached,
        localPath: '/documents/b.pdf',
      );

      final CloudBrowserState state = root.copyWith(imported: <String>{'a'});

      expect(state.isImported(fresh), isTrue);
      expect(state.isImported(old), isTrue);
      expect(state.isImported(entry(id: 'c')), isFalse);
    });
  });
}
