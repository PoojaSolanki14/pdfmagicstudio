import '../constants/app_constants.dart';

/// Form and input validation.
///
/// Every method returns `null` when valid and an error string when not, which
/// is exactly what `TextFormField.validator` expects.
abstract final class Validators {
  // Deliberately permissive: the authoritative check is the confirmation
  // email, and an over-strict regex rejects valid addresses.
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? email(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) return 'Enter your email address';
    if (!_email.hasMatch(input)) return 'That does not look like an email';
    return null;
  }

  static String? password(String? value) {
    final String input = value ?? '';
    if (input.isEmpty) return 'Enter a password';
    if (input.length < 8) return 'Use at least 8 characters';
    if (!input.contains(RegExp(r'[A-Za-z]'))) return 'Include a letter';
    if (!input.contains(RegExp(r'\d'))) return 'Include a number';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) return 'Confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? required(String? value, {String field = 'This field'}) =>
      (value ?? '').trim().isEmpty ? '$field is required' : null;

  static String? fileName(String? value) {
    final String input = (value ?? '').trim();
    if (input.isEmpty) return 'Enter a file name';
    if (input.length > 120) return 'That name is too long';
    if (RegExp(r'[<>:"/\\|?*]').hasMatch(input)) {
      return r'Avoid the characters < > : " / \ | ? *';
    }
    if (input.startsWith('.')) return 'A name cannot start with a dot';
    return null;
  }

  /// PDF open/owner password. PDF's own limit for the classic security handler
  /// is 32 bytes; longer strings are silently truncated by most readers, which
  /// would leave the user unable to open their own file elsewhere.
  static String? pdfPassword(String? value) {
    final String input = value ?? '';
    if (input.isEmpty) return 'Enter a password';
    if (input.length < 4) return 'Use at least 4 characters';
    if (input.length > 32) return 'Use 32 characters or fewer';
    return null;
  }

  // Page-range parsing deliberately does not live here. It moved to
  // `PageExpression` in features/pdf_operations/domain/page_selection.dart when
  // Phase 3 needed open bounds (`8-`), keywords (`odd`), typographic dashes and
  // a structured reason for a rejection — none of which a string-returning
  // validator can express. Two parsers that disagree about what `1-3, 5` means
  // is exactly the bug that would never be found.

  /// True when [extension] (with or without a dot) is one the app accepts.
  static bool isSupportedExtension(String extension) {
    final String normalised = extension.replaceFirst('.', '').toLowerCase();
    return AppConstants.allSupportedExtensions.contains(normalised);
  }

  static bool isPdf(String path) => path.toLowerCase().endsWith('.pdf');
}
