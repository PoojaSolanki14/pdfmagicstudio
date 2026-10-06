import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';

/// One onboarding slide.
@immutable
class OnboardingPage {
  const OnboardingPage({
    required this.title,
    required this.body,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color accent;
}

/// The onboarding narrative.
///
/// Four slides, each answering one question a new user actually has: what is
/// this, what can it do, where do my files go, and is my data safe. Privacy is
/// last because it is the objection that stops installs, and it is genuinely
/// true here — the on-device tools never upload anything.
abstract final class OnboardingContent {
  static const List<OnboardingPage> pages = <OnboardingPage>[
    OnboardingPage(
      title: 'Every PDF tool, in one app',
      body:
          'Merge, split, compress, convert, sign and protect documents without '
          'leaving your phone.',
      icon: Icons.picture_as_pdf_rounded,
      accent: AppColors.brandViolet,
    ),
    OnboardingPage(
      title: 'Scan like a pro',
      body:
          'Turn any page into a crisp PDF with automatic edge detection, and '
          'make it searchable with on-device text recognition.',
      icon: Icons.document_scanner_rounded,
      accent: AppColors.toolScan,
    ),
    OnboardingPage(
      title: 'Your library, organised',
      body:
          'Recents, favourites and tags keep the document you need one tap '
          'away — and it all works offline.',
      icon: Icons.folder_special_rounded,
      accent: AppColors.toolCloud,
    ),
    OnboardingPage(
      title: 'Private by default',
      body:
          'On-device tools process your files locally. Nothing is uploaded '
          'unless you choose a cloud feature.',
      icon: Icons.lock_rounded,
      accent: AppColors.success,
    ),
  ];
}

/// Tracks whether onboarding has been completed.
///
/// A `Notifier<bool>` rather than a one-shot future because the router watches
/// it: finishing onboarding must trigger a redirect, not just a `setState`.
class OnboardingController extends Notifier<bool> {
  @override
  bool build() => ref
      .read(preferencesServiceProvider)
      .getBool(StorageKeys.onboardingComplete);

  Future<void> complete() async {
    if (state) return;
    state = true;
    final PreferencesService prefs = ref.read(preferencesServiceProvider);
    await prefs.setBool(StorageKeys.onboardingComplete, value: true);
    if (!prefs.contains(StorageKeys.firstLaunchAt)) {
      await prefs.setDateTime(StorageKeys.firstLaunchAt, DateTime.now());
    }
  }

  /// Test and settings hook — replays onboarding from the start.
  Future<void> reset() async {
    state = false;
    await ref
        .read(preferencesServiceProvider)
        .setBool(StorageKeys.onboardingComplete, value: false);
  }
}

final NotifierProvider<OnboardingController, bool> onboardingCompleteProvider =
    NotifierProvider<OnboardingController, bool>(
      OnboardingController.new,
      name: 'onboardingComplete',
    );
