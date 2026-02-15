import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/shared/config_controller.dart';

typedef ConfigViewBuilder = Widget Function(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> config,
);

class ConfigAsyncView extends ConsumerWidget {
  const ConfigAsyncView({
    required this.builder,
    super.key,
  });

  final ConfigViewBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configState = ref.watch(appConfigControllerProvider);
    return configState.when(
      data: (Map<String, dynamic> config) => builder(context, ref, config),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.error_outline, size: 36),
                const SizedBox(height: 12),
                Text(
                  'No se pudo cargar la configuracion',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.read(appConfigControllerProvider.notifier).reload();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
