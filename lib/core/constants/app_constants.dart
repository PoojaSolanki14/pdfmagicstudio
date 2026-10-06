/// Immutable, build-independent facts about the application.
abstract final class AppConstants {
  static const String appName = 'PDF Magic Studio';
  static const String appTagline = 'Smart PDF Tools';
  static const String supportEmail = 'support@pdfmagicstudio.com';
  static const String privacyPolicyUrl =
      'https://pdfmagicstudio.com/privacy-policy';
  static const String termsUrl = 'https://pdfmagicstudio.com/terms';

  /// Shown under the app name on the licences page.
  ///
  /// No year: a hard-coded one is wrong every January, and a computed one
  /// changes what a golden renders depending on the day it runs.
  static const String legalese = '© PDF Magic Studio';
  static const String androidPackage = 'com.pdfmagicstudio.pdf_magic_studio';
  static const String iosBundleId = 'com.pdfmagicstudio.pdfMagicStudio';

  /// Directory names created under the app's documents directory.
  static const String documentsFolder = 'PDF Magic Studio';
  static const String outputFolder = 'Output';
  static const String scansFolder = 'Scans';
  static const String signaturesFolder = 'Signatures';
  static const String thumbnailsFolder = 'Thumbnails';
  static const String tempFolder = 'Temp';

  /// Temporary artefacts older than this are swept on every cold start.
  static const Duration tempFileTtl = Duration(hours: 24);

  /// Number of entries kept in the "Recent" list before the oldest is evicted.
  static const int maxRecentFiles = 60;

  /// Number of stored search terms.
  static const int maxSearchHistory = 20;

  /// Free-tier ceilings, enforced by the entitlement layer in Phase 11.
  static const int freeDailyOperations = 5;
  static const int freeMaxBatchFiles = 3;
  static const int freeMaxFileSizeBytes = 25 * 1024 * 1024;

  /// Files larger than this are always processed on a background isolate,
  /// never on the UI thread, regardless of the operation.
  static const int isolateThresholdBytes = 2 * 1024 * 1024;

  /// Supported input extensions, lower-case, without the leading dot.
  static const Set<String> pdfExtensions = <String>{'pdf'};
  static const Set<String> imageExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'bmp',
    'heic',
    'heif',
  };
  static const Set<String> officeExtensions = <String>{
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
  };
  static const Set<String> textExtensions = <String>{
    'txt',
    'rtf',
    'html',
    'htm',
  };

  static Set<String> get allSupportedExtensions => <String>{
    ...pdfExtensions,
    ...imageExtensions,
    ...officeExtensions,
    ...textExtensions,
  };
}
