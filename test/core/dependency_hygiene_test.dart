import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps `pubspec.yaml` honest about what the app actually uses.
///
/// Phase 12 removed ten packages that had been declared since earlier phases
/// and never imported: two renderers for artwork that was never drawn, a second
/// file picker, an image codec the compression engine does not use, a network
/// image cache in an app that loads no network images, and three Firebase SDKs.
/// None of that was visible in a diff — a dependency is added in one line and
/// nothing ever says it stopped being needed. It is not free either: it is
/// download size, plugin registration on every cold start, and on Android a
/// merged manifest that grows permissions and services nobody wrote down.
///
/// So the check is mechanical: every dependency is imported somewhere under
/// `lib/`, and the ones that cannot be — packages whose whole job is to put a
/// file in the build rather than to be called — are named here with the reason.
void main() {
  /// Declared, never imported, and correct to keep.
  ///
  /// Adding a name here is a claim that the package does its work without being
  /// called from Dart — it puts a file in the build. That claim should be
  /// written down beside the dependency in `pubspec.yaml` too, not only here.
  ///
  /// Both entries were found the same way: by removing them and building. One
  /// broke at run time, one produced a build warning. Neither showed up in
  /// `flutter analyze`, which is the entire reason this list is written down
  /// rather than rediscovered.
  const Map<String, String> assetOnly = <String, String>{
    'flutter': 'the SDK itself',
    // Ships libisar. Without it the app analyses cleanly and cannot open its
    // database on a device.
    'isar_community_flutter_libs': 'bundles the Isar native library',
    // Ships the CupertinoIcons font. `AppTheme` pulls in the Cupertino widget
    // set for the iOS page transition, so the icon tree-shaker finds icons in
    // that family and warns that their font is absent.
    'cupertino_icons': 'bundles the font the Cupertino widgets reference',
  };

  late final List<String> declared;

  setUpAll(() {
    final List<String> lines = File('pubspec.yaml').readAsLinesSync();

    // A hand-rolled read of the one block, rather than a YAML parser: the file
    // is ours, its shape is stable, and the alternative is a dev dependency
    // added by a test about not having unnecessary dependencies.
    final int start = lines.indexWhere(
      (String l) => l.trim() == 'dependencies:',
    );
    expect(start, isNot(-1), reason: 'pubspec has no dependencies block');

    final List<String> names = <String>[];
    for (final String line in lines.skip(start + 1)) {
      // The block ends at the next top-level key.
      if (line.isNotEmpty && !line.startsWith(' ') && !line.startsWith('#')) {
        break;
      }
      final RegExpMatch? match = RegExp(r'^  ([a-z0-9_]+):').firstMatch(line);
      if (match != null) names.add(match.group(1)!);
    }
    declared = names;
  });

  test('the dependency block parses to something plausible', () {
    // Guards the parsing above: a regex that quietly matched nothing would make
    // every check below vacuously pass.
    expect(declared.length, greaterThan(20));
    expect(declared, contains('go_router'));
    expect(declared, contains('syncfusion_flutter_pdf'));
  });

  test('every dependency is imported by the app or explained here', () {
    final String source = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .map((File f) => f.readAsStringSync())
        .join('\n');

    final List<String> unused = <String>[
      for (final String name in declared)
        if (!assetOnly.containsKey(name) && !source.contains('package:$name/'))
          name,
    ];

    expect(
      unused,
      isEmpty,
      reason:
          'declared but never imported. Either use it, remove it, or add it to '
          'assetOnly with the reason it cannot be imported.',
    );
  });

  test('the explained exceptions are still declared', () {
    // The other direction: a package removed from pubspec should not leave a
    // justification behind claiming the build still needs it.
    for (final String name in assetOnly.keys) {
      if (name == 'flutter') continue;
      expect(
        declared,
        contains(name),
        reason: '$name is explained in this test but no longer declared',
      );
    }
  });

  test('every declared asset directory exists and holds something', () {
    // An asset directory that has been emptied still builds, still ships, and
    // still reads as though the app has artwork. Two of them did.
    final List<String> lines = File('pubspec.yaml').readAsLinesSync();
    final Iterable<String> assetPaths = lines
        .map((String l) => RegExp(r'^\s+- (assets/\S+)').firstMatch(l))
        .nonNulls
        .map((RegExpMatch m) => m.group(1)!);

    expect(assetPaths, isNotEmpty);
    for (final String path in assetPaths) {
      if (path.endsWith('/')) {
        final Directory dir = Directory(path);
        expect(dir.existsSync(), isTrue, reason: '$path is declared, missing');
        expect(
          dir.listSync().whereType<File>(),
          isNotEmpty,
          reason: '$path is declared and empty',
        );
      } else {
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    }
  });
}
