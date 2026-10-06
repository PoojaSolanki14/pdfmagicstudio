import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../database/entities/cloud_cache_entity.dart';
import '../../domain/cloud_entry.dart';

/// The list of backends, with the unavailable ones still on it.
///
/// Hiding what a build cannot do produces a screen that looks complete and
/// quietly is not: someone who knows the app advertises Dropbox and cannot find
/// the button concludes they are looking in the wrong place. So every provider
/// the app knows about is listed, and the ones that cannot be used say which of
/// the three reasons applies — no credentials in this build, no implementation
/// yet, or, for iCloud, nothing that credentials would ever fix.
class CloudProviderGrid extends StatelessWidget {
  const CloudProviderGrid({
    required this.available,
    required this.onSelected,
    super.key,
  });

  /// Providers this build can actually browse.
  final List<CloudProviderInfo> available;

  final ValueChanged<CloudProviderInfo> onSelected;

  @override
  Widget build(BuildContext context) {
    final Set<CloudProvider> usable = available
        .map((CloudProviderInfo info) => info.provider)
        .toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final CloudProviderInfo info
            in CloudProviderInfo.values) ...<Widget>[
          _ProviderCard(
            info: info,
            onTap: usable.contains(info.provider)
                ? () => onSelected(info)
                : null,
            unavailableReason: usable.contains(info.provider)
                ? null
                : _reasonFor(info),
          ),
          AppSpacing.vSm,
        ],
      ],
    );
  }

  /// Why a provider cannot be used, in the terms that matter to whoever is
  /// reading it.
  ///
  /// The three cases are genuinely different and collapsing them into "not
  /// available" would waste the one sentence the user gets. A missing
  /// `--dart-define` is fixable by whoever built the app; a missing
  /// implementation is fixable by nobody today; iCloud is not a gap at all.
  static String _reasonFor(CloudProviderInfo info) {
    final String? key = info.configurationKey;
    if (key == null) {
      return 'Not a gap in this app. Apple exposes no browse API for iCloud '
          'Drive — it appears inside the system file picker instead, which the '
          'ordinary Import button already opens.';
    }
    if (!info.isConfigured) {
      return 'This build was not given $key, so there are no credentials to '
          'connect with.';
    }
    return 'This build has credentials for ${info.label}, but the app does not '
        'speak it yet. Google Drive is the backend this release implements.';
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.info,
    required this.onTap,
    required this.unavailableReason,
  });

  final CloudProviderInfo info;
  final VoidCallback? onTap;
  final String? unavailableReason;

  @override
  Widget build(BuildContext context) {
    final bool isAvailable = onTap != null;

    return Opacity(
      opacity: isAvailable ? 1 : 0.55,
      child: Material(
        color: context.colors.surfaceContainerLow,
        borderRadius: AppRadii.rMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.rMd,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              border: Border.all(color: context.colors.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: AppRadii.rSm,
                    color: info.accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(info.icon, size: 22, color: info.accent),
                ),
                AppSpacing.hLg,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(info.label, style: context.texts.titleSmall),
                      AppSpacing.vXxs,
                      Text(
                        unavailableReason ?? info.detail,
                        style: context.texts.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isAvailable) ...<Widget>[
                  AppSpacing.hSm,
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
