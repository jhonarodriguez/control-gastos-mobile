import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class SalaryPage extends ConsumerStatefulWidget {
  const SalaryPage({super.key});

  @override
  ConsumerState<SalaryPage> createState() => _SalaryPageState();
}

class _SalaryPageState extends ConsumerState<SalaryPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _extraConceptController = TextEditingController();
  final TextEditingController _extraValueController = TextEditingController();

  String _lastConfigKey = '';

  @override
  void dispose() {
    _nameController.dispose();
    _salaryController.dispose();
    _budgetController.dispose();
    _extraConceptController.dispose();
    _extraValueController.dispose();
    super.dispose();
  }

  void _syncFormIfNeeded(Map<String, dynamic> config) {
    final String configKey = [
      (config['usuario'] as Map<String, dynamic>? ?? <String, dynamic>{})['nombre'] ?? '',
      (config['sueldo'] as Map<String, dynamic>? ?? <String, dynamic>{})['valor_fijo'] ?? 0,
      config['presupuesto_variables'] ?? 0,
    ].join('|');
    if (_lastConfigKey == configKey) {
      return;
    }
    _lastConfigKey = configKey;

    _nameController.text =
        ((config['usuario'] as Map<String, dynamic>? ?? <String, dynamic>{})['nombre'] ?? '')
            .toString();
    _salaryController.text = ConfigUtils.toDouble(
      (config['sueldo'] as Map<String, dynamic>? ?? <String, dynamic>{})['valor_fijo'],
    ).toStringAsFixed(0);
    _budgetController.text =
        ConfigUtils.toDouble(config['presupuesto_variables']).toStringAsFixed(0);
  }

  Future<void> _saveBaseData(Map<String, dynamic> config) async {
    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    updated['usuario'] = (updated['usuario'] as Map<String, dynamic>? ?? <String, dynamic>{});
    updated['sueldo'] = (updated['sueldo'] as Map<String, dynamic>? ?? <String, dynamic>{});

    (updated['usuario'] as Map<String, dynamic>)['nombre'] = _nameController.text.trim();
    (updated['sueldo'] as Map<String, dynamic>)['valor_fijo'] =
        ConfigUtils.parseCurrencyInput(_salaryController.text);
    updated['presupuesto_variables'] =
        ConfigUtils.parseCurrencyInput(_budgetController.text);

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Datos guardados' : 'No se pudo guardar')),
    );
  }

  Future<void> _addExtraIncome(Map<String, dynamic> config) async {
    final String concept = _extraConceptController.text.trim();
    final double value = ConfigUtils.parseCurrencyInput(_extraValueController.text);

    if (concept.isEmpty || value <= 0) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa concepto y valor valido')),
      );
      return;
    }

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final Map<String, dynamic> record = ConfigUtils.ensureCurrentMonthRecord(updated);
    final List<dynamic> entries = (record['ingresos_extra'] as List<dynamic>? ?? <dynamic>[]);
    entries.add(<String, dynamic>{
      'concepto': concept,
      'valor': value,
      'fecha_registro': DateTime.now().toIso8601String(),
    });
    record['ingresos_extra'] = entries;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);

    if (!mounted) {
      return;
    }
    if (ok) {
      _extraConceptController.clear();
      _extraValueController.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Ingreso extra agregado' : 'No se pudo guardar')),
    );
  }

  Future<void> _removeExtraIncome(
    Map<String, dynamic> config,
    int index,
  ) async {
    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final Map<String, dynamic> record = ConfigUtils.ensureCurrentMonthRecord(updated);
    final List<dynamic> entries = (record['ingresos_extra'] as List<dynamic>? ?? <dynamic>[]);
    if (index < 0 || index >= entries.length) {
      return;
    }
    entries.removeAt(index);
    record['ingresos_extra'] = entries;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Ingreso extra eliminado' : 'No se pudo guardar')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        _syncFormIfNeeded(config);

        final List<Map<String, dynamic>> extra =
            ConfigUtils.extraIncomeItems(ConfigUtils.deepCopy(config));
        final double totalExtra =
            extra.fold<double>(0, (double sum, Map<String, dynamic> item) {
          return sum + ConfigUtils.toDouble(item['valor']);
        });

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Configuracion base', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _salaryController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Sueldo mensual (COP)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _budgetController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Presupuesto variables (COP)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _saveBaseData(config),
                        icon: const Icon(Icons.save),
                        label: const Text('Guardar'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Ingresos extra del mes actual',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _extraConceptController,
                        decoration: const InputDecoration(
                          labelText: 'Concepto',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _extraValueController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Valor (COP)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _addExtraIncome(config),
                        icon: const Icon(Icons.add),
                        label: const Text('Agregar ingreso extra'),
                      ),
                      const SizedBox(height: 12),
                      Text('Total mes: ${Formatters.money(totalExtra)}'),
                      const SizedBox(height: 8),
                      if (extra.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('No hay ingresos extra registrados en este mes.'),
                        )
                      else
                        ...extra.asMap().entries.map(
                              (MapEntry<int, Map<String, dynamic>> entry) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text((entry.value['concepto'] ?? '').toString()),
                                subtitle: Text(
                                  (entry.value['fecha_registro'] ?? '').toString(),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      Formatters.money(
                                        ConfigUtils.toDouble(entry.value['valor']),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _removeExtraIncome(config, entry.key),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
