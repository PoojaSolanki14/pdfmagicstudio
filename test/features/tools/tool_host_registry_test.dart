import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/config/build_phase.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/providers/core_providers.dart';
import 'package:pdf_magic_studio/core/services/preferences_service.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/features/premium/domain/entitlement.dart';
import 'package:pdf_magic_studio/features/premium/providers/premium_providers.dart';
import 'package:pdf_magic_studio/features/tools/presentation/tool_host_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Text unique to the "not built yet" screen.
const String _inDevelopmentMarker = 'Ships in phase';

/// Text unique to the paid-tool screen.
///
/// The wording a build without accounts shows. Where accounts exist the button
/// offers one instead, because Pro comes with it — see `_ToolLocked`.
const String _lockedMarker = 'See what Pro includes';

late PreferencesService _preferences;

/// Pumps a tool with the bootstrap services it genuinely needs.
///
/// Phase 11 gave `ToolHostScreen` an entitlement gate, and entitlement is read
/// from preferences — so the host can no longer be rendered in a bare
/// `ProviderScope`. Overriding the real service backed by mock values keeps the
/// test exercising the real gate rather than a stub of it.
Future<void> pumpTool(
  WidgetTester tester,
  String toolId, {
  bool isPro = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesServiceProvider.overrideWithValue(_preferences),
        // Entitlement reads the session — Pro comes with a registered account
        // — and the session comes from whichever auth backend this build has.
        // False selects the local one, which needs nothing but preferences; the
        // Firebase one would reach for a `FirebaseApp` that no test boots.
        firebaseAvailableProvider.overrideWithValue(false),
        if (isPro) entitlementProvider.overrideWith(_ProEntitlement.new),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: ToolHostScreen(toolId: toolId),
      ),
    ),
  );
  // The empty-state and in-development screens both animate in; settling lets
  // their flutter_animate timers retire before the test frame is torn down.
  await tester.pumpAndSettle();
}

/// A controller that reports Pro without touching a store.
class _ProEntitlement extends EntitlementController {
  @override
  Entitlement build() => const Entitlement(tier: EntitlementTier.pro);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    _preferences = PreferencesService(await SharedPreferences.getInstance());
  });

  group('ToolHostScreen registry', () {
    // The gate is `BuildPhase.current`, and bumping it is a one-line change.
    // This is what stops that one line from silently turning a shipped tool
    // into a dead button: every tool the app claims to have must resolve to a
    // real screen, not the in-development placeholder.
    final List<PdfTool> shipped = PdfToolCatalog.all
        .where((PdfTool t) => BuildPhase.hasShipped(t.availableFromPhase))
        .toList(growable: false);

    test('the phase gate declares at least one tool shipped', () {
      expect(
        shipped,
        isNotEmpty,
        reason: 'BuildPhase.current is ${BuildPhase.current}',
      );
    });

    for (final PdfTool tool in shipped) {
      testWidgets('${tool.id} has a registered screen', (
        WidgetTester tester,
      ) async {
        // Rendered as Pro, so a paid tool reaches its real screen rather than
        // the paywall. Without this the entitlement gate would mask a missing
        // screen behind a lock — exactly the failure this test exists to catch.
        await pumpTool(tester, tool.id, isPro: true);

        expect(
          find.textContaining(_inDevelopmentMarker),
          findsNothing,
          reason:
              '${tool.id} ships in phase ${tool.availableFromPhase} but no '
              'screen is registered for it in ToolHostScreen',
        );
        expect(
          find.text(_lockedMarker),
          findsNothing,
          reason: '${tool.id} showed the paywall to a Pro account',
        );
      });
    }

    testWidgets('a tool from a later phase still shows the honest state', (
      WidgetTester tester,
    ) async {
      final PdfTool? future = PdfToolCatalog.all
          .where((PdfTool t) => !BuildPhase.hasShipped(t.availableFromPhase))
          .firstOrNull;

      // Only meaningful while the plan has phases left to ship.
      if (future == null) return;

      await pumpTool(tester, future.id);
      expect(find.textContaining(_inDevelopmentMarker), findsOneWidget);
    });

    testWidgets('an unknown id does not resolve to a tool screen', (
      WidgetTester tester,
    ) async {
      await pumpTool(tester, 'not-a-tool');
      expect(find.text('Tool not found'), findsOneWidget);
    });
  });

  group('the entitlement gate', () {
    final List<PdfTool> paid = PdfToolCatalog.all
        .where(
          (PdfTool t) =>
              t.isPremium && BuildPhase.hasShipped(t.availableFromPhase),
        )
        .toList(growable: false);

    test('the catalog has paid tools to gate', () {
      expect(paid, isNotEmpty);
    });

    for (final PdfTool tool in paid) {
      testWidgets('${tool.id} is locked on the free tier', (
        WidgetTester tester,
      ) async {
        await pumpTool(tester, tool.id);

        expect(
          find.text(_lockedMarker),
          findsOneWidget,
          reason: '${tool.id} is flagged premium but was not gated',
        );
      });
    }

    // The gate must not spill onto the free tools. A free tool behind a paywall
    // is a worse bug than a paid tool in front of one, because nobody reports
    // it — they just leave.
    testWidgets('free tools are not gated', (WidgetTester tester) async {
      final List<PdfTool> free = PdfToolCatalog.all
          .where(
            (PdfTool t) =>
                !t.isPremium && BuildPhase.hasShipped(t.availableFromPhase),
          )
          .toList(growable: false);

      expect(free, isNotEmpty);

      for (final PdfTool tool in free.take(6)) {
        await pumpTool(tester, tool.id);
        expect(
          find.text(_lockedMarker),
          findsNothing,
          reason: '${tool.id} is free but was gated',
        );
      }
    });
  });
}
