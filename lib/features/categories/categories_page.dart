import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  Future<void> _addCategory(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
  ) async {
    final TextEditingController controller = TextEditingController();
    final bool? accepted = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Agregar categoria'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    if (accepted != true) {
      return;
    }

    final String name = controller.text.trim();
    if (name.isEmpty) {
      return;
    }

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final List<dynamic> raw = updated['categorias_gastos'] as List<dynamic>? ?? <dynamic>[];
    final List<String> list = raw.whereType<String>().toList();
    if (list.contains(name)) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La categoria ya existe')),
      );
      return;
    }
    list.add(name);
    updated['categorias_gastos'] = list;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Categoria agregada' : 'No se pudo guardar')),
    );
  }

  Future<void> _editCategory(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
    int index,
    String oldName,
  ) async {
    final TextEditingController controller = TextEditingController(text: oldName);
    final bool? accepted = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Editar categoria'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    if (accepted != true) {
      return;
    }

    final String newName = controller.text.trim();
    if (newName.isEmpty) {
      return;
    }

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final List<String> list =
        (updated['categorias_gastos'] as List<dynamic>? ?? <dynamic>[])
            .whereType<String>()
            .toList();
    if (list.any((String value) => value == newName && value != oldName)) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ese nombre ya existe')),
      );
      return;
    }
    list[index] = newName;
    updated['categorias_gastos'] = list;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Categoria actualizada' : 'No se pudo guardar')),
    );
  }

  Future<void> _removeCategory(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
    int index,
    String name,
  ) async {
    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: const Text('Eliminar categoria'),
            content: Text('Se eliminara "$name".'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) {
      return;
    }

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final List<String> list =
        (updated['categorias_gastos'] as List<dynamic>? ?? <dynamic>[])
            .whereType<String>()
            .toList();
    if (index < 0 || index >= list.length) {
      return;
    }
    list.removeAt(index);
    updated['categorias_gastos'] = list;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Categoria eliminada' : 'No se pudo guardar')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        final List<String> categories =
            (config['categorias_gastos'] as List<dynamic>? ?? <dynamic>[])
                .whereType<String>()
                .toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Categorias (${categories.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _addCategory(context, ref, config),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (categories.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay categorias configuradas.'),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.asMap().entries.map((MapEntry<int, String> entry) {
                    return Chip(
                      label: Text(entry.value),
                      onDeleted: () => _removeCategory(
                        context,
                        ref,
                        config,
                        entry.key,
                        entry.value,
                      ),
                      deleteIcon: const Icon(Icons.delete_outline),
                      avatar: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _editCategory(
                          context,
                          ref,
                          config,
                          entry.key,
                          entry.value,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}
