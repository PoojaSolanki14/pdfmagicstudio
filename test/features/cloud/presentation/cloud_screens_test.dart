import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/features/cloud/domain/cloud_entry.dart';
import 'package:pdf_magic_studio/features/cloud/presentation/cloud_backup_screen.dart';
import 'package:pdf_magic_studio/features/cloud/presentation/cloud_import_screen.dart';
import 'package:pdf_magic_studio/features/cloud/presentation/widgets/cloud_provider_grid.dart';

Future<void> pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(theme: AppTheme.light, home: child),
    ),
  );
  await tester.pumpAndSettle();
}

PdfTool toolFor(String id) => PdfToolCatalog.byId(id)!;

void main() {
  // Both cloud screens must render their honest state in a build with no
  // Firebase credentials *without touching a bootstrap-supplied service*. That
  // is not a detail of the test harness: it is what lets the screen say "not in
  // this build" instead of throwing on a provider that only exists in a fully
  // booted app.
  group('an unconfigured build', () {
    testWidgets('cloud import says the capability is not present', (
      WidgetTester tester,
    ) async {
      await pump(tester, CloudImportScreen(tool: toolFor('cloud-import')));

      expect(find.text('Not in this build'), findsOneWidget);
      // Points at what does work rather than leaving a dead end.
      expect(find.textContaining('system file picker'), findsOneWidget);
    });

    testWidgets('cloud backup says the capability is not present', (
      WidgetTester tester,
    ) async {
      await pump(tester, CloudBackupScreen(tool: toolFor('cloud-backup')));

      expect(find.text('Not in this build'), findsOneWidget);
      expect(find.textContaining('flutterfire configure'), findsOneWidget);
    });
  });

  group('CloudProviderGrid', () {
    testWidgets('lists every backend, including the unusable ones', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: CloudProviderGrid(
              available: const <CloudProviderInfo>[],
              onSelected: (_) {},
            ),
          ),
        ),
      );

      // Hiding what a build cannot do produces a screen that looks complete and
      // quietly is not.
      for (final CloudProviderInfo info in CloudProviderInfo.values) {
        expect(find.text(info.label), findsOneWidget, reason: info.label);
      }
    });

    testWidgets('says a missing define is what stops a provider', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: CloudProviderGrid(
              available: const <CloudProviderInfo>[],
              onSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.textContaining('DROPBOX_CLIENT_ID'), findsOneWidget);
    });

    testWidgets('does not blame credentials for iCloud', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: CloudProviderGrid(
              available: const <CloudProviderInfo>[],
              onSelected: (_) {},
            ),
          ),
        ),
      );

      // Apple exposes no browse API, so no amount of configuration would light
      // it up and the row must not imply otherwise.
      expect(find.textContaining('Not a gap in this app'), findsOneWidget);
    });

    testWidgets('an available provider is tappable', (
      WidgetTester tester,
    ) async {
      CloudProviderInfo? chosen;

      await pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: CloudProviderGrid(
              available: const <CloudProviderInfo>[
                CloudProviderInfo.googleDrive,
              ],
              onSelected: (CloudProviderInfo info) => chosen = info,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Google Drive'));
      await tester.pumpAndSettle();

      expect(chosen, CloudProviderInfo.googleDrive);
    });
  });
}
