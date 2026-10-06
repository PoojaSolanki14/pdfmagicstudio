import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/pdf_operation.dart';
import 'package:pdf_magic_studio/features/pdf_operations/presentation/widgets/operation_result_sheet.dart';
import 'package:pdf_magic_studio/features/pdf_operations/providers/pdf_operations_providers.dart';

/// The result sheet describes what a tool produced.
///
/// Through Phase 7 every tool produced a PDF, so "Document ready" was always
/// true and the PDF icon was always right. Phase 8 produces JPEGs, text files and
/// Word documents, and calling forty page renders a "document" sends the user
/// looking for one file. These cases pin the wording to what was actually written.
void main() {
  late Directory scratch;

  setUp(() => scratch = Directory.systemTemp.createTempSync('result_sheet'));
  tearDown(() => scratch.deleteSync(recursive: true));

  /// A real file, because the sheet reads its size off disk.
  File fileNamed(String name) =>
      File('${scratch.path}${Platform.pathSeparator}$name')
        ..writeAsBytesSync(List<int>.filled(2048, 0));

  Future<void> pumpSheet(WidgetTester tester, List<File> files) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: OperationResultSheet(
              result: PdfJobSucceeded(
                OperationOutput(files: files, toolId: 'test'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a single PDF is still called a document', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[fileNamed('report.pdf')]);

    expect(find.text('Document ready'), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
  });

  testWidgets('a single image is called an image', (WidgetTester tester) async {
    await pumpSheet(tester, <File>[fileNamed('page 1.jpg')]);

    expect(find.text('Image ready'), findsOneWidget);
    expect(find.byIcon(Icons.image_rounded), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsNothing);
  });

  testWidgets('a single text file is called a text file', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[fileNamed('report.txt')]);

    expect(find.text('Text file ready'), findsOneWidget);
    expect(find.byIcon(Icons.text_snippet_rounded), findsOneWidget);
  });

  testWidgets('a Word document is described neutrally', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[fileNamed('report.docx')]);

    expect(find.text('File ready'), findsOneWidget);
  });

  testWidgets('several images are counted as images', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[
      fileNamed('page 1.jpg'),
      fileNamed('page 2.jpg'),
      fileNamed('page 3.jpg'),
    ]);

    expect(find.text('3 images ready'), findsOneWidget);
  });

  testWidgets('several PDFs are counted as documents', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[
      fileNamed('part 1.pdf'),
      fileNamed('part 2.pdf'),
    ]);

    expect(find.text('2 documents ready'), findsOneWidget);
  });

  // Extract Images legitimately produces JPEG photographs and PNG diagrams from
  // the same document, so the headline must not claim whichever came first.
  testWidgets('a mixed set falls back to the neutral word', (
    WidgetTester tester,
  ) async {
    await pumpSheet(tester, <File>[
      fileNamed('image 1.jpg'),
      fileNamed('image 2.png'),
      fileNamed('notes.txt'),
    ]);

    expect(find.text('3 files ready'), findsOneWidget);
  });

  // Nothing in the library means nothing to open in the in-app viewer, which is
  // the state every non-PDF output lands in.
  testWidgets('output not in the library says so', (WidgetTester tester) async {
    await pumpSheet(tester, <File>[fileNamed('page 1.jpg')]);

    expect(find.textContaining('Saved to your device'), findsOneWidget);
  });
}
