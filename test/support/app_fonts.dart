import 'dart:convert';

import 'package:flutter/services.dart';

/// Loads every face the app renders with into the test's font registry.
///
/// Without this, `flutter_test` draws text in its placeholder font, and two
/// kinds of test then measure the wrong thing. A golden becomes a picture of
/// boxes — a valid regression test that cannot catch a wrong weight or a line
/// that wraps in the wrong place. A contrast check becomes worse than useless:
/// the placeholder glyphs cover their pixels differently from real ones, so the
/// darkest pixel inside a short run of text is an antialiased edge rather than
/// the text colour, and the guideline reports a ratio of 1.94 for a pairing
/// that is really about 7. Which is to say it invents failures on short strings
/// and passes long ones, and nothing about the output says why.
///
/// Two sources, because the app has two kinds of font and only one of them is
/// declared the way Flutter expects.
///
/// `FontManifest.json` covers the families declared through pubspec — which is
/// how the icon font arrives. Without it every `Icon` is an empty square.
///
/// The Inter faces are loaded by hand because they are plain assets rather than
/// a declared family: google_fonts finds them by filename at run time. Their
/// family names are its internal ones — `Inter_600`, not `Inter` — since that
/// is what `AppTypography` puts on every style. Registering them under the name
/// a human would write would load a font nothing asks for.
Future<void> loadAppFonts() async {
  final List<dynamic> manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;

  for (final dynamic entry in manifest) {
    final Map<String, dynamic> family = entry as Map<String, dynamic>;
    final FontLoader loader = FontLoader(family['family'] as String);
    for (final dynamic font in family['fonts'] as List<dynamic>) {
      loader.addFont(
        rootBundle.load((font as Map<String, dynamic>)['asset'] as String),
      );
    }
    await loader.load();
  }

  const Map<String, String> interFaces = <String, String>{
    'Inter_regular': 'assets/fonts/Inter-Regular.ttf',
    'Inter_500': 'assets/fonts/Inter-Medium.ttf',
    'Inter_600': 'assets/fonts/Inter-SemiBold.ttf',
    'Inter_700': 'assets/fonts/Inter-Bold.ttf',
  };

  for (final MapEntry<String, String> face in interFaces.entries) {
    final FontLoader loader = FontLoader(face.key)
      ..addFont(rootBundle.load(face.value));
    await loader.load();
  }
}
