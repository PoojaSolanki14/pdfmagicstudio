import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/conversion_api_client.dart';
import '../data/syncfusion_conversion_repository.dart';
import '../domain/conversion_repository.dart';

/// The conversion service client.
///
/// Kept as its own provider rather than being constructed inside the repository
/// so a test can override it, and so its `http.Client` — which holds a connection
/// pool — is closed when the provider is disposed rather than leaked for the life
/// of the app.
final Provider<ConversionApiClient> conversionApiClientProvider =
    Provider<ConversionApiClient>((Ref ref) {
      final ConversionApiClient client = ConversionApiClient();
      ref.onDispose(client.close);
      return client;
    }, name: 'conversionApiClient');

final Provider<ConversionRepository> conversionRepositoryProvider =
    Provider<ConversionRepository>(
      (Ref ref) => SyncfusionConversionRepository(
        ref.watch(fileSystemServiceProvider),
        apiClient: ref.watch(conversionApiClientProvider),
      ),
      name: 'conversionRepository',
    );

/// Whether this build has a conversion service to talk to.
///
/// Read by the four Office screens so they can say "not part of this build"
/// rather than offering a button that spends ten seconds failing to resolve a
/// host. A provider rather than a direct [AppConfig] read so a test can flip it.
///
/// Depends on the *client* rather than on [conversionRepositoryProvider], and
/// that is load-bearing rather than tidiness. The repository needs
/// `fileSystemServiceProvider`, which only exists after bootstrap has run — so
/// routing this question through it would make merely *rendering* one of these
/// four screens require a fully booted app. The answer comes from compile-time
/// configuration and should cost nothing to ask.
final Provider<bool> conversionServiceAvailableProvider = Provider<bool>(
  (Ref ref) => ref.watch(conversionApiClientProvider).isConfigured,
  name: 'conversionServiceAvailable',
);
