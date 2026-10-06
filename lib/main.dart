import 'bootstrap.dart';

/// Entry point.
///
/// Everything real happens in [bootstrap], so a caller that wants to start the
/// app — a driver, a future integration test — runs the sequence that ships
/// rather than a second copy of it. Nothing does yet: `integration_test` cannot
/// be a dependency of this project without breaking the Android release build,
/// which `docs/release.md` explains.
Future<void> main() => bootstrap();
