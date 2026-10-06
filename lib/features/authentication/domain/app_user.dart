import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// How the current session was established.
enum AuthMethod { anonymous, email, google, apple, guest }

/// The signed-in user, as the app understands them.
///
/// Deliberately not `firebase_auth.User`: the presentation layer must not
/// depend on the auth vendor, and `guest` sessions have no Firebase identity at
/// all.
@immutable
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.method,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isEmailVerified = false,
    this.createdAt,
    this.lastSignInAt,
  });

  /// A local-only session, used when Firebase is unconfigured or unreachable.
  ///
  /// Everything in this app works offline; requiring a round trip to a cloud
  /// service before a user can merge two PDFs would be a poor trade.
  const AppUser.guest()
    : id = 'guest',
      method = AuthMethod.guest,
      email = null,
      displayName = null,
      photoUrl = null,
      isEmailVerified = false,
      createdAt = null,
      lastSignInAt = null;

  final String id;
  final AuthMethod method;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isEmailVerified;
  final DateTime? createdAt;
  final DateTime? lastSignInAt;

  bool get isGuest => method == AuthMethod.guest;

  bool get isAnonymous => method == AuthMethod.anonymous || isGuest;

  /// True when the account can sync to the cloud — a guest or anonymous session
  /// has nowhere durable to sync to.
  bool get canSync => !isAnonymous;

  /// Best available label for the account row in Settings.
  ///
  /// Falls back to the local part of the address rather than the whole thing.
  /// A full address is both wider than the row (it ellipsises on anything but a
  /// short domain) and more than the screen needs to say — the user knows which
  /// account they signed in with, and the row is identifying it, not reciting
  /// it. Accounts created with a name, and Google accounts, never reach this
  /// branch because `displayName` is set.
  String get label {
    final String? name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final String? address = email?.trim();
    if (address != null && address.isNotEmpty) {
      final int at = address.indexOf('@');
      // `at == 0` would leave an empty string, so only split a real local part.
      return at > 0 ? address.substring(0, at) : address;
    }

    return isGuest ? 'Guest' : 'Signed in';
  }

  /// One or two letters for the avatar fallback.
  String get initials {
    final String source = displayName?.trim().isNotEmpty ?? false
        ? displayName!.trim()
        : (email ?? 'G');
    final List<String> parts = source
        .split(RegExp(r'[\s@._-]+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  AppUser copyWith({
    String? displayName,
    String? photoUrl,
    bool? isEmailVerified,
    DateTime? lastSignInAt,
  }) => AppUser(
    id: id,
    method: method,
    email: email,
    displayName: displayName ?? this.displayName,
    photoUrl: photoUrl ?? this.photoUrl,
    isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    createdAt: createdAt,
    lastSignInAt: lastSignInAt ?? this.lastSignInAt,
  );

  @override
  List<Object?> get props => <Object?>[
    id,
    method,
    email,
    displayName,
    photoUrl,
    isEmailVerified,
  ];
}
