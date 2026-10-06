import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/convert/data/text_markup.dart';

void main() {
  group('htmlToPlainText', () {
    test('keeps the words and drops the tags', () {
      expect(
        htmlToPlainText('<p>Hello <strong>world</strong></p>'),
        'Hello world',
      );
    });

    test('removes script and style bodies entirely', () {
      const String html = '''
<html><head><style>p { color: red }</style></head>
<body><script>alert('hi')</script><p>Only this</p></body></html>''';

      final String text = htmlToPlainText(html);
      expect(text, 'Only this');
      expect(text, isNot(contains('color')));
      expect(text, isNot(contains('alert')));
    });

    test('strips comments', () {
      expect(htmlToPlainText('<p>A<!-- hidden -->B</p>'), 'AB');
    });

    test('turns block boundaries and breaks into paragraph structure', () {
      expect(htmlToPlainText('<p>One</p><p>Two</p>'), 'One\n\nTwo');
      expect(htmlToPlainText('A<br>B'), 'A\nB');
    });

    test('list items keep a marker, because a flat run loses the list', () {
      expect(
        htmlToPlainText('<ul><li>First</li><li>Second</li></ul>'),
        contains('•'),
      );
    });

    test('collapses the blank-line runs that nested closers produce', () {
      final String text = htmlToPlainText(
        '<div><table><tr><td>A</td></tr></table></div><p>B</p>',
      );
      expect(text, isNot(contains('\n\n\n')));
    });

    test('decodes the entities documents actually contain', () {
      expect(htmlToPlainText('<p>a &lt; b &amp; c</p>'), 'a < b & c');
      expect(htmlToPlainText('<p>caf&#233;</p>'), 'café');
      expect(htmlToPlainText('<p>caf&#xe9;</p>'), 'café');
      expect(htmlToPlainText('<p>A&nbsp;B</p>'), 'A B');
    });

    // `&amp;` is decoded last on purpose. Decoding it first would turn the text
    // `&amp;lt;` into `<`, which the tag stripper has already run past — so a
    // document that was showing an escaped tag would silently lose it.
    test('a doubly-escaped entity stays text rather than becoming a tag', () {
      expect(htmlToPlainText('<p>&amp;lt;div&amp;gt;</p>'), '&lt;div&gt;');
    });

    test('an empty or whitespace document yields an empty string', () {
      expect(htmlToPlainText(''), '');
      expect(htmlToPlainText('   \n  '), '');
      expect(htmlToPlainText('<p></p>'), '');
    });

    test('malformed markup still yields its text', () {
      // A strict parser would refuse this. Approximate text beats no text.
      expect(htmlToPlainText('<p>Unclosed <b>bold'), 'Unclosed bold');
    });
  });

  group('rtfToPlainText', () {
    test('keeps body text and drops control words', () {
      expect(rtfToPlainText(r'{\rtf1\ansi\deff0 Hello world}'), 'Hello world');
    });

    // The font and colour tables are definitions, not prose. Without skipping
    // them the output starts with a list of typeface names.
    test('skips the header tables', () {
      const String rtf =
          r'{\rtf1\ansi{\fonttbl{\f0\froman Times New Roman;}}'
          r'{\colortbl;\red255\green0\blue0;}Actual text}';

      final String text = rtfToPlainText(rtf);
      expect(text, 'Actual text');
      expect(text, isNot(contains('Times')));
      expect(text, isNot(contains('red')));
    });

    test('skips ignorable destinations', () {
      expect(rtfToPlainText(r'{\rtf1{\*\generator Word 16.0;}Kept}'), 'Kept');
    });

    test('par and line become the breaks they mean', () {
      expect(rtfToPlainText(r'{\rtf1 One\par Two}'), 'One\n\nTwo');
      expect(rtfToPlainText(r'{\rtf1 One\line Two}'), 'One\nTwo');
    });

    test('hex escapes become their characters', () {
      // \'e9 is é in Latin-1, which is what this form is overwhelmingly used for.
      expect(rtfToPlainText(r"{\rtf1 caf\'e9}"), 'café');
    });

    test('escaped braces and backslashes survive as literals', () {
      expect(rtfToPlainText(r'{\rtf1 a\{b\}c\\d}'), r'a{b}c\d');
    });

    test('a numeric parameter is consumed with its control word', () {
      // `\fs24` is a size, not the text "24".
      expect(rtfToPlainText(r'{\rtf1\fs24 Sized text}'), 'Sized text');
      expect(rtfToPlainText(r'{\rtf1\li-360 Negative}'), 'Negative');
    });

    test('the single space after a control word belongs to the word', () {
      // `\b Bold` is bold-on then "Bold", not " Bold" with a leading space.
      expect(rtfToPlainText(r'{\rtf1\b Bold}'), 'Bold');
    });

    test('raw newlines in the source are formatting, not content', () {
      expect(rtfToPlainText('{\\rtf1 One\nTwo}'), 'OneTwo');
    });

    test('typographic control words become their characters', () {
      expect(
        rtfToPlainText(r'{\rtf1 \ldblquote quoted\rdblquote}'),
        '“quoted”',
      );
      expect(rtfToPlainText(r'{\rtf1 a\emdash b}'), 'a—b');
    });

    test('an empty document yields an empty string', () {
      expect(rtfToPlainText(''), '');
      expect(rtfToPlainText('   '), '');
      expect(rtfToPlainText(r'{\rtf1}'), '');
    });

    test('unbalanced braces do not throw', () {
      expect(rtfToPlainText(r'{\rtf1 text'), 'text');
      expect(rtfToPlainText(r'text}}}}'), 'text');
    });

    test('a trailing backslash at the very end does not throw', () {
      expect(() => rtfToPlainText('{\\rtf1 text\\'), returnsNormally);
    });
  });
}
