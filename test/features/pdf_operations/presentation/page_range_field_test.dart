import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_selection.dart';
import 'package:pdf_magic_studio/features/pdf_operations/presentation/widgets/page_range_field.dart';

void main() {
  /// Pumps the field and returns a sink recording every value it reports.
  Future<List<PageSelection?>> pump(
    WidgetTester tester, {
    int pageCount = 20,
    String initial = '',
  }) async {
    final List<PageSelection?> reported = <PageSelection?>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PageRangeField(
            pageCount: pageCount,
            initialExpression: initial,
            onChanged: reported.add,
          ),
        ),
      ),
    );
    await tester.pump();
    return reported;
  }

  testWidgets('reports the parsed selection as the user types', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester);

    await tester.enterText(find.byType(TextField), '1-3, 7');
    await tester.pump();

    expect(reported.last, isNotNull);
    expect(reported.last!.toExpression(), '1-3, 7');
  });

  testWidgets('shows what it understood', (WidgetTester tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), '1-3');
    await tester.pump();

    expect(find.text('3 pages · 1–3'), findsOneWidget);
  });

  testWidgets('reports null and shows the reason for bad input', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester);

    await tester.enterText(find.byType(TextField), '9-4');
    await tester.pump();

    expect(reported.last, isNull);
    expect(find.text(PageExpressionError.reversed.message), findsOneWidget);
  });

  testWidgets('stays quiet while a range is still being typed', (
    WidgetTester tester,
  ) async {
    // "4-" is not yet a range, but telling someone mid-keystroke that their
    // input is invalid is hostile. The error waits until the fragment is done.
    await pump(tester);

    await tester.enterText(find.byType(TextField), '4-');
    await tester.pump();

    expect(find.text(PageExpressionError.malformed.message), findsNothing);
  });

  testWidgets('rejects a page past the end of the document', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester, pageCount: 5);

    await tester.enterText(find.byType(TextField), '9');
    await tester.pump();

    expect(reported.last, isNull);
    expect(find.text(PageExpressionError.outOfBounds.message), findsOneWidget);
  });

  testWidgets('parses its initial expression without waiting for input', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester, initial: '2-4');

    expect(reported, isNotEmpty);
    expect(reported.last!.toExpression(), '2-4');
  });

  testWidgets('the shortcut chips fill the field in', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester, pageCount: 6);

    await tester.tap(find.text('Odd'));
    await tester.pump();

    expect(reported.last!.toExpression(), '1, 3, 5');
    expect(find.text('All pages'), findsOneWidget);
  });

  testWidgets('clearing the field reports no selection rather than an error', (
    WidgetTester tester,
  ) async {
    final List<PageSelection?> reported = await pump(tester, initial: '1-3');

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    expect(reported.last, isNull);
    expect(find.text(PageExpressionError.empty.message), findsNothing);
  });
}
