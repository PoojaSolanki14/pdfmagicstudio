import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/services/app_info_service.dart';

void main() {
  group('AppRelease', () {
    test('labels a build with both numbers', () {
      const AppRelease release = AppRelease(
        version: '1.0.0',
        build: '14',
        packageId: 'com.pdfmagicstudio.pdf_magic_studio',
      );

      // Both parts, in the order a support conversation asks for them. The
      // version alone cannot tell two builds of a release apart, which is
      // exactly the pair of builds a bug report needs to distinguish.
      expect(release.label, '1.0.0 (14)');
    });

    test('does not hide a build number the platform left empty', () {
      // An iOS build whose CFBundleVersion was not substituted reads as an
      // empty string rather than throwing. Showing `1.0.0 ()` is right: it is
      // visibly wrong, where silently printing `1.0.0` would look correct and
      // send the reader looking for a build that does not exist.
      const AppRelease release = AppRelease(
        version: '1.0.0',
        build: '',
        packageId: 'com.pdfmagicstudio.pdf_magic_studio',
      );

      expect(release.label, '1.0.0 ()');
    });
  });
}
