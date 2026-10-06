import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../convert/presentation/widgets/choice_cards.dart';
import '../../files/domain/library_file.dart';
import '../domain/cloud_browser_state.dart';
import '../domain/cloud_entry.dart';
import '../providers/cloud_providers.dart';
import 'widgets/cloud_breadcrumbs.dart';
import 'widgets/cloud_entry_tile.dart';
import 'widgets/cloud_provider_grid.dart';

/// Browse a remote provider and bring documents into the library.
///
/// **It downloads; it does not link.** An imported file is a copy on this
/// device, catalogued exactly like one picked from local storage — same page
/// count, same encryption check, same thumbnail. It is not a live view of the
/// remote file and does not change when the original does. The screen says so,
/// because "import from Drive" reasonably suggests either.
///
/// **It never writes to the provider.** The scope requested is read-only, so
/// nothing here can rename, move or delete anything in a user's Drive. That is a
/// property of the grant rather than a promise about the code, which is why it
/// is worth stating.
class CloudImportScreen extends ConsumerStatefulWidget {
  const CloudImportScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<CloudImportScreen> createState() => _CloudImportScreenState();
}

class _CloudImportScreenState extends ConsumerState<CloudImportScreen> {
  /// Null while the provider list is showing. Chosen locally rather than in the
  /// controller so backing out to the list does not tear down a live session.
  CloudProviderInfo? _provider;

  final TextEditingController _search = TextEditingController();

  /// Drive's search is a network round trip per keystroke otherwise, and its
  /// rate limit is not generous.
  final Debouncer _searchDebounce = Debouncer(
    duration: const Duration(milliseconds: 450),
  );

  @override
  void dispose() {
    _searchDebounce.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<CloudProviderInfo> available = ref.watch(
      browsableCloudProvidersProvider,
    );

    if (available.isEmpty) return _UnavailableScreen(tool: widget.tool);

    final CloudProviderInfo? provider = _provider;
    if (provider == null) {
      return _ProviderPicker(
        tool: widget.tool,
        available: available,
        onSelected: _openProvider,
      );
    }

    return _BrowserScreen(
      tool: widget.tool,
      provider: provider,
      searchController: _search,
      onSearchChanged: _onSearchChanged,
      onBackToProviders: _backToProviders,
      onImport: _import,
    );
  }

  Future<void> _openProvider(CloudProviderInfo info) async {
    setState(() => _provider = info);
    await ref.read(cloudBrowserProvider.notifier).open(info.provider);
  }

  void _backToProviders() {
    _search.clear();
    setState(() => _provider = null);
  }

  void _onSearchChanged(String term) {
    void apply() {
      if (!mounted) return;
      unawaited(ref.read(cloudBrowserProvider.notifier).search(term));
    }

    // Clearing the field is a decision, not typing. Waiting out the debounce
    // before the folder comes back would make the X button feel broken.
    if (term.trim().isEmpty) {
      _searchDebounce.flush(apply);
      return;
    }
    _searchDebounce(apply);
  }

  Future<void> _import(CloudEntry entry) async {
    final Result<LibraryFile> result = await ref
        .read(cloudBrowserProvider.notifier)
        .import(entry);

    if (!mounted) return;

    result.fold(
      onSuccess: (LibraryFile file) =>
          AppFeedback.success(context, 'Added ${file.displayName}'),
      onFailure: (Failure failure) => AppFeedback.failure(context, failure),
    );
  }
}

// ---------------------------------------------------------------------------
// Provider list
// ---------------------------------------------------------------------------

class _ProviderPicker extends StatelessWidget {
  const _ProviderPicker({
    required this.tool,
    required this.available,
    required this.onSelected,
  });

  final PdfTool tool;
  final List<CloudProviderInfo> available;
  final ValueChanged<CloudProviderInfo> onSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.label)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Where from?', style: context.texts.titleMedium),
                  AppSpacing.vSm,
                  Text(
                    'Choose a service to browse. Files you pick are downloaded '
                    'onto this device and added to your library.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  AppSpacing.vXl,

                  CloudProviderGrid(
                    available: available,
                    onSelected: onSelected,
                  ),

                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.download_rounded,
                    message:
                        'An imported file is a copy. It does not stay linked to '
                        'the original, so a change made in the cloud later will '
                        'not appear here — import it again to pick that up.',
                  ),
                  AppSpacing.vMd,
                  const ToolNotice(
                    icon: Icons.lock_outline_rounded,
                    message:
                        'Read-only. This app asks for permission to read your '
                        'files and nothing else, so it cannot rename, move or '
                        'delete anything in your cloud storage.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Browser
// ---------------------------------------------------------------------------

class _BrowserScreen extends ConsumerWidget {
  const _BrowserScreen({
    required this.tool,
    required this.provider,
    required this.searchController,
    required this.onSearchChanged,
    required this.onBackToProviders,
    required this.onImport,
  });

  final PdfTool tool;
  final CloudProviderInfo provider;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onBackToProviders;
  final ValueChanged<CloudEntry> onImport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CloudBrowserState state = ref.watch(cloudBrowserProvider);
    final CloudBrowserController controller = ref.read(
      cloudBrowserProvider.notifier,
    );

    return PopScope<void>(
      // Leaving mid-download would orphan the transfer: the scratch file is
      // deleted in a `finally`, but the user would be left wondering whether
      // the document arrived.
      canPop: !state.isImportingAny,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop) {
          AppFeedback.info(context, 'A file is still downloading.');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(provider.label),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            // Not `BackButton`, which would pop the route: this unwinds the
            // browser's own state first. That also means the label it would
            // have inherited from `MaterialLocalizations` has to be supplied
            // here, or the control announces itself as just "button".
            tooltip: 'Back',
            // Back unwinds one step at a time, in the order the user built it
            // up: out of a search first, then up the folder path, and only then
            // out of the provider. Jumping straight to the provider list from a
            // search would discard a folder the user had walked into.
            onPressed: state.isImportingAny
                ? null
                : () {
                    if (state.isSearching) {
                      searchController.clear();
                      onSearchChanged('');
                    } else if (state.isAtRoot) {
                      onBackToProviders();
                    } else {
                      controller.goUp();
                    }
                  },
          ),
          actions: <Widget>[
            if (state.isConnected)
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: state.isLoading ? null : controller.refresh,
              ),
            if (state.isConnected)
              PopupMenuButton<String>(
                onSelected: (String value) {
                  if (value == 'disconnect') _disconnect(context, ref);
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'disconnect',
                    child: Text(
                      'Disconnect ${state.account?.label ?? provider.label}',
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(child: _body(context, ref, state, controller)),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    CloudBrowserState state,
    CloudBrowserController controller,
  ) {
    return switch (state.connection) {
      CloudConnection.restoring => const Center(
        child: CircularProgressIndicator(),
      ),
      CloudConnection.disconnected ||
      CloudConnection.connecting => _ConnectPrompt(
        provider: provider,
        isBusy: state.connection == CloudConnection.connecting,
        failure: state.failure,
        onConnect: controller.connect,
      ),
      CloudConnection.connected => _Listing(
        state: state,
        controller: controller,
        searchController: searchController,
        onSearchChanged: onSearchChanged,
        onImport: onImport,
      ),
    };
  }

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Disconnect ${provider.label}?',
      message:
          'This app forgets its permission to read your files, and the folder '
          'listings it has cached are deleted. Documents you have already '
          'imported stay in your library.',
      confirmLabel: 'Disconnect',
      isDestructive: true,
      icon: Icons.link_off_rounded,
    );
    if (!confirmed) return;

    await ref.read(cloudBrowserProvider.notifier).disconnect();
  }
}

/// Shown before a grant exists.
///
/// It says what the app will be able to see *before* the consent screen appears,
/// rather than leaving the Google dialog to be the first the user hears of it.
/// The dialog says "See and download all your Google Drive files", which is
/// alarming without the sentence that explains why an import browser needs it.
class _ConnectPrompt extends StatelessWidget {
  const _ConnectPrompt({
    required this.provider,
    required this.isBusy,
    required this.failure,
    required this.onConnect,
  });

  final CloudProviderInfo provider;
  final bool isBusy;
  final Failure? failure;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSpacing.vXl,
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: AppRadii.rXxl,
                    color: provider.accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(provider.icon, size: 42, color: provider.accent),
                ),
              ),
              AppSpacing.vXl,
              Text(
                'Connect ${provider.label}',
                style: context.texts.headlineSmall,
                textAlign: TextAlign.center,
              ),
              AppSpacing.vSm,
              Text(
                provider.detail,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),

              AppSpacing.vXl,
              const ToolNotice(
                icon: Icons.visibility_outlined,
                message:
                    'The permission Google asks for is read access to your '
                    'whole Drive. A browser needs it: the narrower permission '
                    'only ever shows files this app itself created, which for '
                    'an import screen is an empty folder.',
              ),
              AppSpacing.vMd,
              const ToolNotice(
                icon: Icons.phone_android_rounded,
                message:
                    'Your files are read straight onto this device. Nothing '
                    'passes through a server belonging to this app, and no '
                    'listing of your Drive leaves the phone.',
              ),

              if (failure != null) ...<Widget>[
                AppSpacing.vXl,
                ToolNotice(
                  icon: Icons.error_outline_rounded,
                  isWarning: true,
                  message: failure!.message,
                ),
              ],

              AppSpacing.vXxl,
              PrimaryButton(
                label: 'Connect ${provider.label}',
                icon: Icons.link_rounded,
                isLoading: isBusy,
                onPressed: isBusy ? null : onConnect,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Listing extends StatelessWidget {
  const _Listing({
    required this.state,
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.onImport,
  });

  final CloudBrowserState state;
  final CloudBrowserController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<CloudEntry> onImport;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: SearchBar(
            controller: searchController,
            hintText: 'Search ${state.account?.label ?? 'your files'}',
            leading: const Icon(Icons.search_rounded),
            trailing: <Widget>[
              if (state.isSearching)
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Clear search',
                  onPressed: () {
                    searchController.clear();
                    onSearchChanged('');
                  },
                ),
            ],
            onChanged: onSearchChanged,
          ),
        ),

        if (state.isSearching)
          const _Banner(
            icon: Icons.info_outline_rounded,
            message:
                'Drive matches whole words from the start — searching "port" '
                'will not find "report". That is the server\'s behaviour, not '
                'this app\'s.',
          )
        else
          CloudBreadcrumbs(path: state.path, onTap: controller.goTo),

        if (state.listing.isFromCache && !state.isLoading)
          const _Banner(
            icon: Icons.history_rounded,
            message:
                'Showing what was in this folder last time. Refreshing from '
                'the server.',
          ),

        if (state.failure != null && state.entries.isNotEmpty)
          _Banner(
            icon: Icons.cloud_off_rounded,
            isWarning: true,
            message: state.failure!.message,
          ),

        Expanded(child: _entries(context)),
      ],
    );
  }

  Widget _entries(BuildContext context) {
    if (state.isLoading) {
      return ListView.builder(
        itemCount: 8,
        itemBuilder: (BuildContext context, int _) => const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              ShimmerBox(width: 40, height: 40, borderRadius: AppRadii.rSm),
              AppSpacing.hLg,
              Expanded(child: ShimmerBox(height: 14)),
            ],
          ),
        ),
      );
    }

    final Failure? failure = state.failure;
    if (failure != null && state.entries.isEmpty) {
      return ErrorStateView(failure: failure, onRetry: controller.refresh);
    }

    if (state.entries.isEmpty) {
      return EmptyStateView(
        icon: state.isSearching
            ? Icons.search_off_rounded
            : Icons.folder_open_rounded,
        title: state.isSearching ? 'Nothing matched' : 'Nothing here',
        message: state.isSearching
            ? 'No file in this account has a name starting with that.'
            : 'This folder is empty.',
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.builder(
        // One past the end when there is more: the last row is the pager.
        itemCount: state.entries.length + (state.listing.hasMore ? 1 : 0),
        itemBuilder: (BuildContext context, int index) {
          if (index >= state.entries.length) {
            return _LoadMoreRow(
              isLoading: state.isLoadingMore,
              onLoad: controller.loadMore,
            );
          }

          final CloudEntry entry = state.entries[index];
          return CloudEntryTile(
            entry: entry,
            isImporting: state.isImporting(entry),
            progress: state.importProgressOf(entry),
            isImported: state.isImported(entry),
            onTap: entry.isFolder
                ? () => controller.enter(entry)
                : entry.isImportable
                ? () => onImport(entry)
                : null,
          );
        },
      ),
    );
  }
}

/// The pager at the foot of a listing.
///
/// A button rather than an infinite scroll. Each page is a network request the
/// user is paying for on a mobile plan, and firing one because a thumb drifted
/// past the bottom of a thousand-file folder is not a thing to do on their
/// behalf.
class _LoadMoreRow extends StatelessWidget {
  const _LoadMoreRow({required this.isLoading, required this.onLoad});

  final bool isLoading;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : TextButton.icon(
                onPressed: onLoad,
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('Show more'),
              ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.message,
    this.isWarning = false,
  });

  final IconData icon;
  final String message;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      color: isWarning
          ? context.colors.errorContainer.withValues(alpha: 0.35)
          : context.colors.surfaceContainerLow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: context.colors.onSurfaceVariant),
          AppSpacing.hSm,
          Expanded(
            child: Text(
              message,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when no backend in this build can be browsed.
///
/// A real screen, like the one the Office conversions show for a missing
/// service: the tool is not broken and the user has not done anything wrong, so
/// the honest thing is to say what the situation is and point at what does work.
class _UnavailableScreen extends StatelessWidget {
  const _UnavailableScreen({required this.tool});

  final PdfTool tool;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.label)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppSpacing.vXl,
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rXxl,
                        color: tool.accent.withValues(alpha: 0.12),
                      ),
                      child: Icon(
                        Icons.cloud_off_rounded,
                        size: 42,
                        color: tool.accent,
                      ),
                    ),
                  ),
                  AppSpacing.vXl,
                  Text(
                    'Not in this build',
                    style: context.texts.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  Text(
                    'Cloud import needs credentials for a storage service, and '
                    'this build was not given any. Nothing is broken and there '
                    'is nothing to retry — the capability is simply not part of '
                    'this copy of the app.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.phone_android_rounded,
                    message:
                        'The Import button on the Files tab opens the system '
                        'file picker, which on both platforms lists Drive, '
                        'Dropbox, OneDrive and iCloud Drive as sources. It is '
                        'more clicks and it works today.',
                  ),
                  AppSpacing.vMd,
                  const ToolNotice(
                    icon: Icons.settings_ethernet_rounded,
                    message:
                        'Google Drive comes on with a configured Firebase '
                        'project — the OAuth client ships in the same '
                        'google-services.json — and needs no further code '
                        'change.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
