import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// The cipher a document is encrypted with.
///
/// Three of the five PDF has, because the other two are not defensible: 40-bit
/// RC4 is breakable on a phone, and the revision-6 variant of AES-256 adds
/// nothing over the revision-5 one except readers that reject it.
enum EncryptionStrength {
  aes256(
    'AES 256-bit',
    'The strongest option. Needs a reader from 2009 or later.',
  ),
  aes128('AES 128-bit', 'Strong, and opens in essentially every reader.'),
  rc4x128(
    'RC4 128-bit',
    'For readers too old to understand AES. Weaker — choose it only if you '
        'have to.',
  );

  const EncryptionStrength(this.label, this.detail);

  final String label;
  final String detail;
}

/// One thing a reader may or may not let someone do with a document.
///
/// These are *requests*, not enforcement. The PDF spec has no way to make a
/// reader obey them — the flags are honoured by convention, and a determined
/// user with the open password can strip them. The permissions screen says so
/// rather than letting someone believe a permission is a lock.
enum DocumentPermission {
  printing('Printing', 'Print the document at normal quality'),
  highQualityPrinting('High-quality printing', 'Print at full resolution'),
  copying('Copying text', 'Select and copy text and images'),
  contentEditing('Editing', 'Change the contents of pages'),
  annotating('Commenting', 'Add highlights, notes and other markup'),
  formFilling('Filling forms', 'Complete interactive form fields'),
  assembling('Reorganising', 'Insert, delete and rotate pages'),
  accessibility('Screen readers', 'Extract text for accessibility software');

  const DocumentPermission(this.label, this.detail);

  final String label;
  final String detail;

  /// What a document should allow when nobody has said otherwise. Everything
  /// except the two that change the file, which is the set most people mean by
  /// "read-only".
  static const Set<DocumentPermission> readOnly = <DocumentPermission>{
    printing,
    highQualityPrinting,
    copying,
    formFilling,
    accessibility,
  };

  static const Set<DocumentPermission> all = <DocumentPermission>{
    printing,
    highQualityPrinting,
    copying,
    contentEditing,
    annotating,
    formFilling,
    assembling,
    accessibility,
  };
}

/// How a document is locked down: who can open it, who can change those rules,
/// and what everyone else is allowed to do.
///
/// One value covers all three security tools because they are three views of
/// the same PDF structure. Protect sets an open password; permissions sets an
/// owner password and a flag set; unlock clears both. Modelling them separately
/// would mean three ways to describe "the document is encrypted" and three
/// chances for them to disagree.
@immutable
class DocumentProtection extends Equatable {
  const DocumentProtection({
    this.openPassword = '',
    this.ownerPassword = '',
    this.strength = EncryptionStrength.aes256,
    this.allowed = DocumentPermission.all,
  });

  /// Nothing set — what [PdfOperationsRepository.removeProtection] writes.
  static const DocumentProtection none = DocumentProtection();

  /// Required to open the document at all. Empty means anyone can open it.
  final String openPassword;

  /// Required to change [allowed] or the passwords. Empty means the
  /// restrictions are advisory to the point of being decorative — any reader
  /// can lift them — which is why [validate] complains when one is missing.
  final String ownerPassword;

  final EncryptionStrength strength;

  /// What a reader holding only [openPassword] may do.
  final Set<DocumentPermission> allowed;

  bool get hasOpenPassword => openPassword.isNotEmpty;

  bool get hasOwnerPassword => ownerPassword.isNotEmpty;

  /// True when the document will carry an `/Encrypt` dictionary at all.
  bool get isEncrypting =>
      hasOpenPassword ||
      hasOwnerPassword ||
      allowed.length != DocumentPermission.all.length;

  bool get isRestricting => allowed.length != DocumentPermission.all.length;

  /// Why this cannot be applied, or null when it can.
  ///
  /// Returns a message rather than a bool so the screen can put it under the
  /// button instead of leaving the user to guess what is wrong.
  String? validate() {
    if (!isEncrypting) {
      return 'Set a password or restrict something — otherwise nothing '
          'changes.';
    }
    if (hasOpenPassword && openPassword.length < 4) {
      return 'The open password needs at least 4 characters.';
    }
    if (openPassword.length > 32 || ownerPassword.length > 32) {
      // PDF's classic security handler truncates at 32 bytes, and a reader
      // that truncates differently would lock the user out of their own file.
      return 'Passwords are limited to 32 characters.';
    }
    if (hasOpenPassword && openPassword == ownerPassword) {
      return 'The two passwords must differ. A reader treats a document whose '
          'passwords match as fully unrestricted.';
    }
    if (isRestricting && !hasOwnerPassword) {
      return 'Restrictions need an owner password. Without one any reader can '
          'lift them.';
    }
    return null;
  }

  DocumentProtection copyWith({
    String? openPassword,
    String? ownerPassword,
    EncryptionStrength? strength,
    Set<DocumentPermission>? allowed,
  }) => DocumentProtection(
    openPassword: openPassword ?? this.openPassword,
    ownerPassword: ownerPassword ?? this.ownerPassword,
    strength: strength ?? this.strength,
    allowed: allowed ?? this.allowed,
  );

  DocumentProtection toggling(DocumentPermission permission) {
    final Set<DocumentPermission> next = Set<DocumentPermission>.of(allowed);
    if (!next.remove(permission)) next.add(permission);
    return copyWith(allowed: next);
  }

  /// One line for the action bar: what the reader will meet.
  String describe() {
    if (!isEncrypting) return 'No password, no restrictions';

    final List<String> parts = <String>[
      if (hasOpenPassword) 'password to open' else 'opens without a password',
      if (isRestricting)
        '${DocumentPermission.all.length - allowed.length} restrictions',
      strength.label,
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => <Object?>[
    openPassword,
    ownerPassword,
    strength,
    allowed,
  ];
}

/// The document properties a PDF carries about itself.
///
/// A deliberate duplicate of the shape `PdfMetadata` has in the files feature:
/// that one is what was *read* off a document and stored on a library row, this
/// one is what is about to be *written*. Keeping them apart is what stops the
/// operations domain importing a feature, and lets this one carry only the four
/// fields a person can meaningfully edit — producer and creator are written by
/// whatever made the file and lying about them helps nobody.
@immutable
class DocumentProperties extends Equatable {
  const DocumentProperties({
    this.title = '',
    this.author = '',
    this.subject = '',
    this.keywords = '',
  });

  static const DocumentProperties empty = DocumentProperties();

  final String title;
  final String author;
  final String subject;

  /// Comma-separated, which is the convention every reader displays.
  final String keywords;

  bool get isEmpty =>
      title.isEmpty && author.isEmpty && subject.isEmpty && keywords.isEmpty;

  DocumentProperties copyWith({
    String? title,
    String? author,
    String? subject,
    String? keywords,
  }) => DocumentProperties(
    title: title ?? this.title,
    author: author ?? this.author,
    subject: subject ?? this.subject,
    keywords: keywords ?? this.keywords,
  );

  /// Trims every field, so a stray space does not count as a value the user
  /// meant to set.
  DocumentProperties trimmed() => DocumentProperties(
    title: title.trim(),
    author: author.trim(),
    subject: subject.trim(),
    keywords: keywords.trim(),
  );

  /// How many of the four fields carry something.
  int get filledCount => <String>[
    title,
    author,
    subject,
    keywords,
  ].where((String v) => v.trim().isNotEmpty).length;

  @override
  List<Object?> get props => <Object?>[title, author, subject, keywords];
}
