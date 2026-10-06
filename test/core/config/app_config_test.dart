import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/config/app_config.dart';

/// The rule that decides whether this build will send a document to a URL.
///
/// Both gateway base URLs are `--dart-define`s, so the transport is chosen by
/// whoever types the build command. That is the failure this guards: an
/// `http://` URL copied from a service's own getting-started page works, so
/// nothing ever surfaces it, and every page uploaded for conversion crosses the
/// network readable.
void main() {
  group('isAcceptableGatewayUrl', () {
    test('accepts HTTPS', () {
      expect(
        AppConfig.isAcceptableGatewayUrl('https://api.pdfmagicstudio.com/v1'),
        isTrue,
      );
    });

    test('accepts a URL with surrounding whitespace', () {
      // A define set from a shell script or a CI variable arrives with a
      // trailing newline more often than anyone expects.
      expect(
        AppConfig.isAcceptableGatewayUrl('  https://api.example.com/v1\n'),
        isTrue,
      );
    });

    test('rejects an empty or absent define', () {
      // The default for AI_API_BASE_URL. An unconfigured build must read as
      // unconfigured rather than as a URL that fails to connect.
      expect(AppConfig.isAcceptableGatewayUrl(''), isFalse);
      expect(AppConfig.isAcceptableGatewayUrl('   '), isFalse);
    });

    test('rejects a bare host with no scheme', () {
      // `Uri.parse` reads this as a *path*, with no host at all — which is why
      // the check cannot simply be "does it have a scheme".
      expect(AppConfig.isAcceptableGatewayUrl('api.example.com'), isFalse);
    });

    test('rejects a scheme that is neither HTTP nor HTTPS', () {
      expect(
        AppConfig.isAcceptableGatewayUrl('ftp://files.example.com'),
        isFalse,
      );
      expect(AppConfig.isAcceptableGatewayUrl('file:///tmp/gateway'), isFalse);
    });

    test('treats plain HTTP as a development-only affordance', () {
      // The asymmetry is the point, so it is asserted in whichever mode the
      // suite runs in rather than skipped. Tests run in debug: HTTP is allowed
      // here, so a gateway on a laptop can be developed against. A release
      // build takes no exceptions, localhost included — nothing is listening on
      // a user's phone, so an `http://127.0.0.1` define there is a mistake with
      // no legitimate reading.
      const String local = 'http://10.0.2.2:8080';
      expect(AppConfig.isAcceptableGatewayUrl(local), !kReleaseMode);
      expect(
        AppConfig.isAcceptableGatewayUrl('http://gateway.example.com'),
        !kReleaseMode,
      );
    });
  });
}
