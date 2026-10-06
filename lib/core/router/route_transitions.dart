import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_spacing.dart';

/// Shared page transitions.
///
/// Material's shared-axis and fade-through patterns encode a hierarchy: fade
/// through for sibling destinations (a tab change, where neither screen is
/// "inside" the other), shared axis for forward navigation into a detail, and a
/// fade-scale for modal, full-screen surfaces such as the viewer.
abstract final class RouteTransitions {
  /// Forward navigation — the new screen is a child of the current one.
  static CustomTransitionPage<T> sharedAxis<T>({
    required Widget child,
    required GoRouterState state,
    SharedAxisTransitionType type = SharedAxisTransitionType.horizontal,
  }) => CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.name,
    child: child,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) => SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: type,
          fillColor: Theme.of(context).scaffoldBackgroundColor,
          child: child,
        ),
  );

  /// Lateral navigation between peers.
  static CustomTransitionPage<T> fadeThrough<T>({
    required Widget child,
    required GoRouterState state,
  }) => CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.name,
    child: child,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) => FadeThroughTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          fillColor: Theme.of(context).scaffoldBackgroundColor,
          child: child,
        ),
  );

  /// Modal, full-screen surfaces such as the reader and the paywall.
  static CustomTransitionPage<T> fadeScale<T>({
    required Widget child,
    required GoRouterState state,
  }) => CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.name,
    child: child,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) => FadeScaleTransition(animation: animation, child: child),
  );

  /// No animation — for the splash and the initial redirect target, where a
  /// transition would only draw attention to a frame the user should not see.
  static NoTransitionPage<T> none<T>({
    required Widget child,
    required GoRouterState state,
  }) => NoTransitionPage<T>(key: state.pageKey, name: state.name, child: child);
}
