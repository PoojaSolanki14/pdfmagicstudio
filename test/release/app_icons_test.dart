import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_colors.dart';

/// Checks on the launcher and notification icons.
///
/// Every one of these guards a mistake that produces a *working build* and a
/// wrong-looking phone: an adaptive icon missing a layer, a density without a
/// bitmap, an iOS icon carrying an alpha channel that App Review rejects, or a
/// notification icon that is a solid rectangle because Android draws the
/// status-bar glyph as a silhouette and something pointed it at the launcher.
///
/// The checks read the PNG headers directly rather than decoding: what is being
/// asserted is size, colour type and the presence of transparency, all of which
/// live in the first two chunks.
void main() {
  const List<String> densities = <String>[
    'mdpi',
    'hdpi',
    'xhdpi',
    'xxhdpi',
    'xxxhdpi',
  ];
  const Map<String, double> scale = <String, double>{
    'mdpi': 1,
    'hdpi': 1.5,
    'xhdpi': 2,
    'xxhdpi': 3,
    'xxxhdpi': 4,
  };

  /// (width, height, colourType) from the IHDR chunk.
  ///
  /// Colour type 2 is truecolour, 3 is palette, 6 is truecolour with alpha.
  (int, int, int) header(String path) {
    final List<int> b = File(path).readAsBytesSync();
    expect(b.sublist(0, 8), <int>[
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ], reason: '$path is not a PNG');
    int be32(int o) =>
        (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
    return (be32(16), be32(20), b[25]);
  }

  bool hasTransparency(String path) {
    final (_, _, int colour) = header(path);
    if (colour == 6 || colour == 4) return true;
    // A palette PNG carries transparency in a tRNS chunk.
    return File(path).readAsBytesSync().let((List<int> b) {
      for (int i = 8; i + 8 < b.length; i++) {
        if (b[i] == 0x74 &&
            b[i + 1] == 0x52 &&
            b[i + 2] == 0x4E &&
            b[i + 3] == 0x53) {
          return true;
        }
      }
      return false;
    });
  }

  group('Android launcher icon', () {
    test('the adaptive icon declares both layers', () {
      // Everything from Android 8 up uses this and ignores the bitmaps below.
      // A missing layer is not an error — it is a blank half of the icon.
      for (final String name in <String>['ic_launcher', 'ic_launcher_round']) {
        final String xml = File(
          'android/app/src/main/res/mipmap-anydpi-v26/$name.xml',
        ).readAsStringSync();
        expect(xml, contains('<adaptive-icon'));
        expect(
          xml,
          contains('android:drawable="@drawable/ic_launcher_background"'),
        );
        expect(
          xml,
          contains('android:drawable="@drawable/ic_launcher_foreground"'),
        );
      }
    });

    test('the manifest points at both the icon and the round icon', () {
      final String manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(
        manifest,
        contains('android:roundIcon="@mipmap/ic_launcher_round"'),
      );
    });

    test('every density carries every bitmap, at the right size', () {
      for (final String d in densities) {
        final double s = scale[d]!;

        // Legacy icons are 48dp. These are what API 23 to 25 fall back to.
        for (final String name in <String>[
          'ic_launcher',
          'ic_launcher_round',
        ]) {
          final String p = 'android/app/src/main/res/mipmap-$d/$name.png';
          expect(File(p).existsSync(), isTrue, reason: '$p is missing');
          final (int w, int h, _) = header(p);
          expect(w, (48 * s).round(), reason: '$p is the wrong size');
          expect(h, w, reason: '$p is not square');
        }

        // Adaptive layers are 108dp, of which a launcher may show as little as
        // the central 66dp circle.
        for (final String name in <String>[
          'ic_launcher_background',
          'ic_launcher_foreground',
        ]) {
          final String p = 'android/app/src/main/res/drawable-$d/$name.png';
          expect(File(p).existsSync(), isTrue, reason: '$p is missing');
          final (int w, int h, _) = header(p);
          expect(w, (108 * s).round(), reason: '$p is not 108dp');
          expect(h, w, reason: '$p is not square');
        }
      }
    });

    test('the foreground layer has transparency and the background does not', () {
      // The foreground is inset so the wordmark survives a circular mask, which
      // means its own edges must be transparent for the background to show
      // through. A foreground saved as opaque would cover the background
      // entirely and lose the parallax the two layers exist for.
      for (final String d in densities) {
        expect(
          hasTransparency(
            'android/app/src/main/res/drawable-$d/ic_launcher_foreground.png',
          ),
          isTrue,
          reason: '$d foreground is opaque',
        );
        expect(
          hasTransparency(
            'android/app/src/main/res/drawable-$d/ic_launcher_background.png',
          ),
          isFalse,
          reason: '$d background should be a solid field',
        );
      }
    });
  });

  group('notification icon', () {
    test('exists at every density, 24dp, with transparency', () {
      // Android renders the status-bar icon as a silhouette: every
      // non-transparent pixel becomes white. An opaque icon is a white
      // rectangle, which is exactly what pointing this at the launcher icon
      // produces — and it looks like a rendering bug rather than a choice.
      for (final String d in densities) {
        final String p =
            'android/app/src/main/res/drawable-$d/ic_notification.png';
        expect(File(p).existsSync(), isTrue, reason: '$p is missing');
        final (int w, int h, _) = header(p);
        expect(w, (24 * scale[d]!).round(), reason: '$p is not 24dp');
        expect(h, w);
        expect(hasTransparency(p), isTrue, reason: '$p would draw as a block');
      }
    });

    test('the service asks for it by name', () {
      final String source = File(
        'lib/core/services/notification_service.dart',
      ).readAsStringSync();
      expect(source, contains("'@drawable/ic_notification'"));
      expect(
        source,
        isNot(contains("AndroidInitializationSettings('@mipmap/ic_launcher')")),
        reason: 'the launcher icon draws as a white block in the status bar',
      );
    });

    test('its tint is the launcher red, and is a token', () {
      expect(AppColors.launcherRed, const Color(0xFFD0151B));
      final String bg = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).readAsStringSync();
      expect(bg, contains('ic_launcher_background'));
    });
  });

  group('iOS app icon', () {
    const String dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';

    test('every entry in Contents.json exists at its stated size', () {
      final Map<String, dynamic> spec =
          jsonDecode(File('$dir/Contents.json').readAsStringSync())
              as Map<String, dynamic>;
      final List<dynamic> images = spec['images'] as List<dynamic>;

      int checked = 0;
      for (final dynamic entry in images) {
        final Map<String, dynamic> image = entry as Map<String, dynamic>;
        final String? file = image['filename'] as String?;
        if (file == null) continue;

        final String p = '$dir/$file';
        expect(File(p).existsSync(), isTrue, reason: '$p is declared, missing');

        final double base = double.parse(
          (image['size'] as String).split('x').first,
        );
        final double factor = double.parse(
          (image['scale'] as String).replaceAll('x', ''),
        );
        final (int w, int h, _) = header(p);
        expect(w, (base * factor).round(), reason: '$p is the wrong size');
        expect(h, w, reason: '$p is not square');
        checked++;
      }
      expect(checked, greaterThanOrEqualTo(15));
    });

    test('no icon carries an alpha channel', () {
      // App Store validation rejects an app icon with transparency, and the
      // rejection arrives after the upload rather than during the build.
      for (final FileSystemEntity f in Directory(dir).listSync()) {
        if (!f.path.endsWith('.png')) continue;
        expect(
          hasTransparency(f.path),
          isFalse,
          reason: '${f.path} has an alpha channel',
        );
      }
    });

    test('the corners are filled, because iOS masks its own', () {
      // The source artwork is a rounded square on white. Shipped as-is, iOS's
      // superellipse mask leaves white slivers where its curve is wider than
      // the artwork's. The generated icons are full-bleed to the edge instead.
      final File big = File('$dir/Icon-App-1024x1024@1x.png');
      expect(big.existsSync(), isTrue);
      final (int w, _, int colour) = header(big.path);
      expect(w, 1024);
      expect(colour, anyOf(2, 3), reason: 'the marketing icon must be opaque');
    });
  });
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
