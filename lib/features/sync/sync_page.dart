import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  bool _syncing = false;
  Map<String, dynamic>? _result;

  Future<void> _saveOnly() async {
    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).saveCurrent();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(ok ? 'Configuracion guardada' : 'No se pudo guardar')),
    );
  }

  Future<void> _syncNow() async {
    setState(() {
      _syncing = true;
    });

    final bool saved =
        await ref.read(appConfigControllerProvider.notifier).saveCurrent();
    if (!saved) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('No se pudo guardar antes de sincronizar')),
        );
      }
      setState(() {
        _syncing = false;
      });
      return;
    }

    final Map<String, dynamic> result =
        await ref.read(appConfigControllerProvider.notifier).syncDrive();
    if (!mounted) {
      return;
    }
    setState(() {
      _result = result;
      _syncing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String baseUrl = ref.watch(apiClientProvider).dio.options.baseUrl;

    return ConfigAsyncView(
      builder:
          (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Conexion API',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('Base URL: $baseUrl'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _saveOnly,
                        icon: const Icon(Icons.save),
                        label: const Text('Guardar configuracion'),
                      ),
                      FilledButton.icon(
                        onPressed: _syncing ? null : _syncNow,
                        icon: _syncing
                            ? const SizedBox.square(
                                dimension: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync),
                        label: Text(
                            _syncing ? 'Sincronizando...' : 'Sync con Drive'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_result != null) ...<Widget>[
                    Text('Resultado:',
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 6),
                    SelectableText(_formatResult(_result!)),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Este flujo usa POST /api/sync-drive del servidor Python actual.',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatResult(Map<String, dynamic> result) {
    final StringBuffer sb = StringBuffer();
    result.forEach((String key, dynamic value) {
      sb.writeln('$key: $value');
    });
    return sb.toString().trim();
  }
}
