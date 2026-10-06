import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../providers/onboarding_controller.dart';

/// Four-slide introduction, shown once on first launch.
///
/// Completion is written to preferences by the controller, and the router
/// redirects in response — this screen does not navigate itself, so there is no
/// way for the "onboarding seen" flag and the current route to disagree.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const List<OnboardingPage> _pages = OnboardingContent.pages;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    await ref.read(hapticServiceProvider).selection();
    if (_isLast) {
      await ref.read(onboardingCompleteProvider.notifier).complete();
      return;
    }
    await _controller.nextPage(
      duration: AppMotion.normal,
      curve: AppMotion.emphasised,
    );
  }

  Future<void> _skip() async {
    await ref.read(hapticServiceProvider).selection();
    await ref.read(onboardingCompleteProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                ),
                child: AnimatedOpacity(
                  opacity: _isLast ? 0 : 1,
                  duration: AppMotion.fast,
                  child: TextButton(
                    onPressed: _isLast ? null : _skip,
                    child: const Text('Skip'),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (int index) => setState(() => _index = index),
                itemBuilder: (BuildContext context, int index) =>
                    _OnboardingSlide(page: _pages[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.lg,
                AppSpacing.xxl,
                AppSpacing.xxl,
              ),
              child: Column(
                children: <Widget>[
                  SmoothPageIndicator(
                    controller: _controller,
                    count: _pages.length,
                    effect: ExpandingDotsEffect(
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 3.2,
                      spacing: 6,
                      activeDotColor: context.colors.primary,
                      dotColor: context.colors.outline,
                    ),
                  ),
                  AppSpacing.vXxl,
                  PrimaryButton(
                    label: _isLast ? 'Get started' : 'Next',
                    icon: _isLast ? Icons.arrow_forward_rounded : null,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.page});

  final OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
                width: 168,
                height: 168,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: page.accent.withValues(alpha: 0.10),
                ),
                child: Icon(page.icon, size: 76, color: page.accent),
              )
              .animate()
              .fadeIn(duration: AppMotion.normal)
              .scale(
                begin: const Offset(0.85, 0.85),
                end: const Offset(1, 1),
                duration: AppMotion.slow,
                curve: AppMotion.emphasised,
              ),
          AppSpacing.vHuge,
          Text(
                page.title,
                style: context.texts.headlineMedium,
                textAlign: TextAlign.center,
              )
              .animate(delay: AppMotion.instant)
              .fadeIn()
              .moveY(begin: 16, end: 0, curve: AppMotion.emphasised),
          AppSpacing.vMd,
          ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  page.body,
                  style: context.texts.bodyLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
              .animate(delay: AppMotion.fast)
              .fadeIn()
              .moveY(begin: 16, end: 0, curve: AppMotion.emphasised),
        ],
      ),
    );
  }
}
