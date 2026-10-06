/// Reducing marked-up text to the words it contains.
///
/// Both functions here throw away formatting on purpose, and the screens say so
/// before anything is converted. It is worth being precise about why, because
/// "we could not be bothered" would be the wrong reading:
///
///  * **HTML is not a document format, it is a program for a layout engine.**
///    Rendering it faithfully means implementing CSS — cascade, box model,
///    floats, flexbox, web fonts — which is a browser. Any PDF library that
///    claims HTML support either embeds one or supports a 1998 subset and
///    silently mangles everything else. Extracting the text and typesetting it
///    cleanly is a worse-looking result that is honest about what it is.
///  * **RTF is a document format, but its formatting is expressed as thousands
///    of control words** whose meaning depends on the destination they appear in.
///    A partial implementation produces output that is right on the author's
///    file and wrong on the next one, which is the worst kind of wrong.
///
/// So: paragraphs and line breaks are preserved, because those are structure the
/// reader depends on. Bold, size, colour, tables and images are not.
library;

/// Plain text from an HTML fragment or document.
///
/// Deliberately not a parser. The job is to get readable text out of markup that
/// may well be malformed, and a strict parser refusing to proceed on an unclosed
/// tag would be a worse answer than approximate text. In order:
///
///  1. `<script>` and `<style>` bodies are removed entirely — their contents are
///     code, not prose, and leaving them in produces pages of CSS.
///  2. Block-level closers and `<br>` become newlines, so paragraph structure
///     survives.
///  3. Remaining tags are dropped.
///  4. Entities are decoded, `&amp;` last so `&amp;lt;` does not become `<`.
///  5. Runs of blank lines collapse to one, which is what the markup meant.
String htmlToPlainText(String html) {
  if (html.trim().isEmpty) return '';

  String text = html;

  // 1 — elements whose content is not text for the reader.
  text = text.replaceAll(
    RegExp(
      r'<(script|style|head|noscript)\b[^>]*>.*?</\1\s*>',
      caseSensitive: false,
      dotAll: true,
    ),
    '',
  );
  text = text.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

  // 2 — structure worth keeping. A list item gains a bullet because a flat run
  // of lines loses the one piece of information a list carries.
  text = text
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<hr\s*/?>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n  • ')
      .replaceAll(
        RegExp(
          r'</(p|div|h[1-6]|li|tr|section|article|header|footer|blockquote|pre|ul|ol|table)\s*>',
          caseSensitive: false,
        ),
        '\n\n',
      )
      .replaceAll(RegExp(r'</t[dh]\s*>', caseSensitive: false), '\t');

  // 3 — everything else that looks like a tag.
  text = text.replaceAll(RegExp(r'<[^>]*>'), '');

  // 4 — entities.
  text = _decodeHtmlEntities(text);

  return _collapseBlankLines(text);
}

/// Plain text from an RTF document.
///
/// RTF is groups in braces, control words starting with a backslash, and text.
/// This walks it once and keeps only the text, honouring the handful of control
/// words that mean "line break" and the two escape forms that encode literal
/// characters. Groups introduced by `{\*` are *ignored destinations* — the spec's
/// own term for content a reader that does not understand them must skip — and
/// so are the header tables (`fonttbl`, `colortbl`, `stylesheet`) whose contents
/// are definitions rather than prose.
///
/// Written as a hand-rolled scanner rather than regexes because the structure is
/// nested and escape handling is positional; a regex pass over RTF gets font
/// names and colour values in the output.
String rtfToPlainText(String rtf) {
  if (rtf.trim().isEmpty) return '';

  final StringBuffer out = StringBuffer();

  /// Brace depth of each group we are currently inside, and whether it is one
  /// whose text must be discarded.
  final List<bool> skipStack = <bool>[false];

  int i = 0;
  final int length = rtf.length;

  while (i < length) {
    final String ch = rtf[i];

    if (ch == '{') {
      skipStack.add(skipStack.last);
      i++;
      continue;
    }

    if (ch == '}') {
      if (skipStack.length > 1) skipStack.removeLast();
      i++;
      continue;
    }

    if (ch == r'\') {
      i++;
      if (i >= length) break;

      final String next = rtf[i];

      // An ignorable destination: `{\*\generator …}`. The group was pushed by
      // the brace; mark it skipped so its text does not reach the output.
      if (next == '*') {
        skipStack[skipStack.length - 1] = true;
        i++;
        continue;
      }

      // `\'hh` — one byte as two hex digits. Latin-1 is the right reading
      // without a codepage table, and is correct for the accented characters
      // this form is overwhelmingly used for.
      if (next == "'") {
        final int hexEnd = i + 3;
        if (hexEnd <= length) {
          final int? code = int.tryParse(
            rtf.substring(i + 1, hexEnd),
            radix: 16,
          );
          if (code != null && !skipStack.last) {
            out.write(String.fromCharCode(code));
          }
          i = hexEnd;
          continue;
        }
        i++;
        continue;
      }

      // An escaped literal: `\\`, `\{`, `\}`.
      if (next == r'\' || next == '{' || next == '}') {
        if (!skipStack.last) out.write(next);
        i++;
        continue;
      }

      if (!_isAsciiLetter(next)) {
        // A control symbol such as `\~` (non-breaking space) or `\-` (optional
        // hyphen). Neither carries text worth keeping.
        i++;
        continue;
      }

      // A control word: letters, then an optional signed numeric parameter,
      // then an optional single space that belongs to the word rather than the
      // text after it.
      final int wordStart = i;
      while (i < length && _isAsciiLetter(rtf[i])) {
        i++;
      }
      final String word = rtf.substring(wordStart, i);

      if (i < length && (rtf[i] == '-' || _isAsciiDigit(rtf[i]))) {
        if (rtf[i] == '-') i++;
        while (i < length && _isAsciiDigit(rtf[i])) {
          i++;
        }
      }
      if (i < length && rtf[i] == ' ') i++;

      if (_rtfHeaderDestinations.contains(word)) {
        skipStack[skipStack.length - 1] = true;
        continue;
      }

      if (!skipStack.last) {
        final String? emitted = _rtfBreaks[word];
        if (emitted != null) out.write(emitted);
      }
      continue;
    }

    // Literal text. Raw newlines in the file are formatting of the RTF source
    // itself and carry no meaning; `\par` is what ends a paragraph.
    if (ch != '\n' && ch != '\r') {
      if (!skipStack.last) out.write(ch);
    }
    i++;
  }

  return _collapseBlankLines(out.toString());
}

/// Control words that produce whitespace in the output.
const Map<String, String> _rtfBreaks = <String, String>{
  'par': '\n\n',
  'line': '\n',
  'tab': '\t',
  'page': '\n\n',
  'sect': '\n\n',
  'emdash': '—',
  'endash': '–',
  'lquote': '‘',
  'rquote': '’',
  'ldblquote': '“',
  'rdblquote': '”',
  'bullet': '•',
};

/// Header groups whose contents are definitions rather than document text.
const Set<String> _rtfHeaderDestinations = <String>{
  'fonttbl',
  'colortbl',
  'stylesheet',
  'listtable',
  'listoverridetable',
  'info',
  'pict',
  'header',
  'footer',
  'footnote',
  'themedata',
  'colorschememapping',
  'latentstyles',
  'datastore',
  'generator',
  'rsidtbl',
  'xmlnstbl',
};

bool _isAsciiLetter(String ch) {
  final int code = ch.codeUnitAt(0);
  return (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);
}

bool _isAsciiDigit(String ch) {
  final int code = ch.codeUnitAt(0);
  return code >= 0x30 && code <= 0x39;
}

/// The named entities that actually appear in documents people convert, plus
/// numeric forms. A complete table is thousands of entries and everything past
/// this handful arrives as `&#nnnn;` in practice.
String _decodeHtmlEntities(String input) {
  String text = input
      .replaceAll(RegExp(r'&nbsp;?', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'&lt;?', caseSensitive: false), '<')
      .replaceAll(RegExp(r'&gt;?', caseSensitive: false), '>')
      .replaceAll(RegExp(r'&quot;?', caseSensitive: false), '"')
      .replaceAll(RegExp(r'&apos;?', caseSensitive: false), "'")
      .replaceAll(RegExp(r'&mdash;?', caseSensitive: false), '—')
      .replaceAll(RegExp(r'&ndash;?', caseSensitive: false), '–')
      .replaceAll(RegExp(r'&hellip;?', caseSensitive: false), '…')
      .replaceAll(RegExp(r'&copy;?', caseSensitive: false), '©')
      .replaceAll(RegExp(r'&bull;?', caseSensitive: false), '•');

  text = text.replaceAllMapped(
    RegExp(r'&#x([0-9a-f]+);?', caseSensitive: false),
    (Match m) => _fromCharCode(int.tryParse(m.group(1)!, radix: 16)),
  );
  text = text.replaceAllMapped(
    RegExp(r'&#(\d+);?'),
    (Match m) => _fromCharCode(int.tryParse(m.group(1)!)),
  );

  // Last, so a doubly-escaped `&amp;lt;` ends as the text `&lt;` rather than a
  // tag delimiter that the tag stripper above has already run past.
  return text.replaceAll(RegExp(r'&amp;?', caseSensitive: false), '&');
}

/// A code point, or an empty string when it is not one a string can hold.
String _fromCharCode(int? code) {
  if (code == null || code < 0 || code > 0x10FFFF) return '';
  // Surrogate halves on their own are not valid scalar values.
  if (code >= 0xD800 && code <= 0xDFFF) return '';
  return String.fromCharCode(code);
}

/// Collapses three or more consecutive newlines to two and trims the ends.
///
/// Markup produces long runs of blank lines from nested closing tags — a
/// `</p></div></td></tr>` chain contributes four. One blank line is the
/// paragraph break the author meant; four is an artefact.
String _collapseBlankLines(String input) => input
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .replaceAll(RegExp(r'[ \t]+\n'), '\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
