import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class DebtsPage extends ConsumerWidget {
  const DebtsPage({super.key});

  Future<void> _upsertDebt({
    required BuildContext context,
    required WidgetRef ref,
    required Map<String, dynamic> config,
    String? editingKey,
  }) async {
    final Map<String, dynamic> debts =
        (config['deudas_fijas'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> current = editingKey == null
        ? <String, dynamic>{}
        : (debts[editingKey] as Map<String, dynamic>? ?? <String, dynamic>{});

    final TextEditingController nameController = TextEditingController(
      text: editingKey == null ? '' : ConfigUtils.humanizeKey(editingKey),
    );
    final TextEditingController valueController = TextEditingController(
      text: ConfigUtils.toDouble(current['valor']).toStringAsFixed(0),
    );
    final TextEditingController detailController = TextEditingController(
      text: (current['detalle'] ?? '').toString(),
    );
    final TextEditingController dayController = TextEditingController(
      text: ConfigUtils.toInt(current['dia_cargo']) == 0
          ? '1'
          : ConfigUtils.toInt(current['dia_cargo']).toString(),
    );

    bool useDay = current.containsKey('dia_cargo') || !current.containsKey('frecuencia');
    String frequency = current['frecuencia']?.toString() ?? 'mensual';
    bool active = current['activo'] is bool ? current['activo'] as bool : true;

    final bool? accepted = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) setState) {
            return AlertDialog(
              title: Text(editingKey == null ? 'Agregar deuda' : 'Editar deuda'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: valueController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Valor (COP)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: detailController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Detalle'),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: useDay,
                      onChanged: (bool value) => setState(() => useDay = value),
                      title: const Text('Programar por dia'),
                    ),
                    if (useDay)
                      TextField(
                        controller: dayController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Dia del mes (1-31)'),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: frequency,
                        decoration: const InputDecoration(labelText: 'Frecuencia'),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: 'mensual',
                            child: Text('Mensual'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'quincenal',
                            child: Text('Quincenal'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'semanal',
                            child: Text('Semanal'),
                          ),
                        ],
                        onChanged: (String? value) {
                          if (value == null) {
                            return;
                          }
                          setState(() => frequency = value);
                        },
                      ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      onChanged: (bool value) => setState(() => active = value),
                      title: const Text('Activa'),
                    ),
                  ],
                ),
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
      },
    );

    if (accepted != true) {
      return;
    }

    final String name = nameController.text.trim();
    if (name.isEmpty) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre obligatorio')),
      );
      return;
    }

    final String slug = ConfigUtils.slugify(name);
    final double value = ConfigUtils.parseCurrencyInput(valueController.text);
    final int day = ConfigUtils.toInt(dayController.text).clamp(1, 31).toInt();

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    updated['deudas_fijas'] =
        (updated['deudas_fijas'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> map = updated['deudas_fijas'] as Map<String, dynamic>;
    if (editingKey != null && editingKey != slug) {
      map.remove(editingKey);
    }

    final Map<String, dynamic> item = <String, dynamic>{
      'valor': value,
      'detalle': detailController.text.trim(),
      'activo': active,
    };
    if (useDay) {
      item['dia_cargo'] = day;
    } else {
      item['frecuencia'] = frequency;
    }
    map[slug] = item;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Deuda guardada' : 'No se pudo guardar')),
    );
  }

  Future<void> _deleteDebt({
    required BuildContext context,
    required WidgetRef ref,
    required Map<String, dynamic> config,
    required String key,
  }) async {
    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: const Text('Eliminar deuda'),
            content: Text('Se eliminara "${ConfigUtils.humanizeKey(key)}".'),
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
    final Map<String, dynamic> map =
        (updated['deudas_fijas'] as Map<String, dynamic>? ?? <String, dynamic>{});
    map.remove(key);
    updated['deudas_fijas'] = map;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Deuda eliminada' : 'No se pudo guardar')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        final Map<String, dynamic> debts =
            (config['deudas_fijas'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final List<MapEntry<String, dynamic>> entries = debts.entries.toList()
          ..sort((MapEntry<String, dynamic> a, MapEntry<String, dynamic> b) {
            return a.key.compareTo(b.key);
          });
        final double total = ConfigUtils.totalDebts(config);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Deudas (${entries.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _upsertDebt(context: context, ref: ref, config: config),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Total: ${Formatters.money(total)}'),
              const SizedBox(height: 10),
              if (entries.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay deudas configuradas.'),
                  ),
                )
              else
                ...entries.map((MapEntry<String, dynamic> entry) {
                  final Map<String, dynamic> item =
                      (entry.value as Map<String, dynamic>? ?? <String, dynamic>{});
                  final bool active = item['activo'] is bool ? item['activo'] as bool : true;
                  final String schedule = item.containsKey('dia_cargo')
                      ? 'Dia ${ConfigUtils.toInt(item['dia_cargo'])}'
                      : (item['frecuencia'] ?? 'mensual').toString();
                  return Card(
                    child: ListTile(
                      title: Text(ConfigUtils.humanizeKey(entry.key)),
                      subtitle: Text(
                        '$schedule | ${item['detalle'] ?? '-'} | ${active ? 'Activa' : 'Inactiva'}',
                      ),
                      trailing: Wrap(
                        spacing: 6,
                        children: <Widget>[
                          Text(Formatters.money(ConfigUtils.toDouble(item['valor']))),
                          IconButton(
                            onPressed: () => _upsertDebt(
                              context: context,
                              ref: ref,
                              config: config,
                              editingKey: entry.key,
                            ),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _deleteDebt(
                              context: context,
                              ref: ref,
                              config: config,
                              key: entry.key,
                            ),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
