/// The delivery plan, encoded so the app can describe its own state.
///
/// `PdfTool.availableFromPhase` is compared against [current] to decide whether
/// a tool routes to its implementation or to the "in development" screen. When
/// a phase ships, [current] is bumped in exactly one place and every affected
/// tool goes live.
abstract final class BuildPhase {
  /// The highest phase whose implementation has landed in this build.
  static const int current = 12;

  static const int total = 12;

  static const Map<int, String> _names = <int, String>{
    1: 'Foundation & architecture',
    2: 'File manager & PDF viewer',
    3: 'Core PDF operations',
    4: 'Scanner & OCR',
    5: 'Annotations & signatures',
    6: 'Security & watermarks',
    7: 'Compression engine',
    8: 'Conversion engine',
    9: 'Cloud integration',
    10: 'AI tools',
    11: 'Premium & notifications',
    12: 'Hardening & release',
  };

  static String nameOf(int phase) => _names[phase] ?? 'a future release';

  static bool hasShipped(int phase) => phase <= current;

  /// Whether any phase remains. False since Phase 12, and read by the About row
  /// so it stops naming a phase rather than reading "12 of 12" forever.
  ///
  /// The rest of this class stays: `availableFromPhase` is still on every tool,
  /// the gate in `ToolHostScreen` still asks, and the answer is now always yes.
  /// Deleting it would mean the next tool added over an unfinished dependency
  /// has nowhere to say so.
  static bool get isPlanComplete => current >= total;
}
