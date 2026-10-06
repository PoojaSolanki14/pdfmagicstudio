import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tool_card.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../files/domain/library_file.dart';
import '../../files/presentation/widgets/file_tile.dart';
import '../../files/providers/library_providers.dart';

/// The dashboard.
///
/// Phase 1 ships the structure and the tool surfaces. The Recents, Favourites
/// and Storage sections are wired to the library repository in Phase 2 — until
/// then they render their real empty states rather than fake rows, so what you
/// see on screen is always the truth about what the app knows.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _openTool(BuildContext context, WidgetRef ref, PdfTool tool) {
    ref.read(hapticServiceProvider).selection();
    ref.read(analyticsServiceProvider).logToolOpened(tool.id);
    context.pushNamed(
      AppRoutes.toolName,
      pathParameters: <String, String>{'toolId': tool.id},
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUser? user = ref.watch(currentUserProvider);
    final bool isOnline = ref.watch(isOnlineProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(child: _Greeting(user: user)),

            if (!isOnline) const SliverToBoxAdapter(child: _OfflineNotice()),

            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Quick tools',
                actionLabel: 'See all',
                onAction: () => context.goNamed(AppRoutes.toolsName),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: context.pageGutter,
                  itemCount: PdfToolCatalog.featured.length,
                  separatorBuilder: (_, _) => AppSpacing.hSm,
                  itemBuilder: (BuildContext context, int index) {
                    final PdfTool tool = PdfToolCatalog.featured[index];
                    return ToolQuickAction(
                      tool: tool,
                      onTap: () => _openTool(context, ref, tool),
                    );
                  },
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Recent files',
                actionLabel: 'All files',
                onAction: () => context.goNamed(AppRoutes.filesName),
              ),
            ),
            const _RecentFilesSection(),

            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'All tools',
                actionLabel: 'Browse',
                onAction: () => context.goNamed(AppRoutes.toolsName),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                context.pageGutter.left,
                0,
                context.pageGutter.right,
                AppSpacing.xxxl,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: context.toolGridColumns,
                  mainAxisSpacing: AppSpacing.md,
                  crossAxisSpacing: AppSpacing.md,
                  childAspectRatio: 0.96,
                ),
                itemCount: PdfToolCatalog.featured.length,
                itemBuilder: (BuildContext context, int index) {
                  final PdfTool tool = PdfToolCatalog.featured[index];
                  return ToolGridCard(
                        tool: tool,
                        onTap: () => _openTool(context, ref, tool),
                      )
                      .animate(delay: Duration(milliseconds: 40 * index))
                      .fadeIn(duration: AppMotion.normal)
                      .moveY(
                        begin: 12,
                        end: 0,
                        duration: AppMotion.normal,
                        curve: AppMotion.emphasised,
                      );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.user});

  final AppUser? user;

  String get _timeOfDay {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.pageGutter.left,
        AppSpacing.lg,
        context.pageGutter.right,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _timeOfDay,
                  style: context.texts.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                AppSpacing.vXxs,
                Text(
                  user == null || user!.isGuest
                      ? 'What are we working on?'
                      : user!.label,
                  style: context.texts.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Goes to the Settings *branch* rather than pushing a page, so the
          // bottom bar follows the move and a second tap on Home returns here.
          // `goNamed` is what the "See all" links above do for the same reason.
          Semantics(
            button: true,
            label: 'Account and settings',
            child: InkWell(
              onTap: () => context.goNamed(AppRoutes.settingsName),
              customBorder: const CircleBorder(),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: context.colors.primary.withValues(alpha: 0.12),
                foregroundImage: user?.photoUrl == null
                    ? null
                    : NetworkImage(user!.photoUrl!),
                // Without a handler a failed decode is rethrown as a framework
                // error; Google's avatar URLs 403 often enough (expired
                // signature, rate limit) that the initials underneath are the
                // expected outcome, not a crash worth reporting.
                onForegroundImageError: user?.photoUrl == null
                    ? null
                    : (Object _, StackTrace? _) {},
                child: Text(
                  user?.initials ?? 'G',
                  style: context.texts.titleSmall?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.pageGutter.left,
        AppSpacing.sm,
        context.pageGutter.right,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          color: context.colors.surfaceContainer,
          border: Border.all(color: context.colors.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.wifi_off_rounded,
              size: 18,
              color: context.colors.onSurfaceVariant,
            ),
            AppSpacing.hMd,
            Expanded(
              child: Text(
                'You are offline. On-device tools still work normally.',
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.pageGutter.left,
        AppSpacing.xxl,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(title, style: context.texts.titleMedium)),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// The dashboard's recent-documents strip.
///
/// A separate `ConsumerWidget` so a library change rebuilds only this section
/// rather than the whole dashboard, including the tool grid above it.
class _RecentFilesSection extends ConsumerWidget {
  const _RecentFilesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<LibraryFile>> recents = ref.watch(
      recentFilesProvider,
    );

    return SliverToBoxAdapter(
      child: recents.when(
        loading: () => const SizedBox(
          height: 168,
          child: Column(
            children: <Widget>[FileTileSkeleton(), FileTileSkeleton()],
          ),
        ),
        error: (Object error, StackTrace stack) => const SizedBox.shrink(),
        data: (List<LibraryFile> files) {
          if (files.isEmpty) {
            // No fixed height: the sliver sizes to the state's natural height,
            // so a larger text scale grows the box instead of clipping it.
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                icon: Icons.history_rounded,
                title: 'No recent files yet',
                message:
                    'Documents you open will appear here so you can pick up '
                    'where you left off.',
                compact: true,
              ),
            );
          }

          return Column(
            children: files
                .take(4)
                .map(
                  (LibraryFile file) => FileListTile(
                    file: file,
                    onTap: () => context.pushNamed(
                      AppRoutes.viewerName,
                      pathParameters: <String, String>{'fileId': '${file.id}'},
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}
