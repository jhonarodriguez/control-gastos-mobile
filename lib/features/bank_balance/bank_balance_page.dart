import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class BankBalancePage extends ConsumerStatefulWidget {
  const BankBalancePage({super.key});

  @override
  ConsumerState<BankBalancePage> createState() => _BankBalancePageState();
}

class _BankBalancePageState extends ConsumerState<BankBalancePage> {
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _currentController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _syncKey = '';

  @override
  void dispose() {
    _startController.dispose();
    _currentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncFields(Map<String, dynamic> config) {
    final Map<String, dynamic> saldo = (config['saldo_bancario'] as Map<String, dynamic>? ??
        <String, dynamic>{});
    final double start = ConfigUtils.currentMonthStartBalance(config);
    final double current = ConfigUtils.toDouble(saldo['valor_actual']);
    final String notes = (saldo['notas'] ?? '').toString();
    final String key = '$start|$current|$notes';
    if (_syncKey == key) {
      return;
    }
    _syncKey = key;

    _startController.text = start.toStringAsFixed(0);
    _currentController.text = current.toStringAsFixed(0);
    _notesController.text = notes;
  }

  Future<void> _saveBalance(Map<String, dynamic> config) async {
    final double start = ConfigUtils.parseCurrencyInput(_startController.text);
    final double current = ConfigUtils.parseCurrencyInput(_currentController.text);
    final String notes = _notesController.text.trim();

    if (start < 0 || current < 0) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saldo invalido')),
      );
      return;
    }

    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    updated['saldo_bancario'] =
        (updated['saldo_bancario'] as Map<String, dynamic>? ?? <String, dynamic>{});
    (updated['saldo_bancario'] as Map<String, dynamic>)['valor_actual'] = current;
    (updated['saldo_bancario'] as Map<String, dynamic>)['moneda'] = 'COP';
    (updated['saldo_bancario'] as Map<String, dynamic>)['ultima_actualizacion'] =
        DateTime.now().toIso8601String();
    (updated['saldo_bancario'] as Map<String, dynamic>)['notas'] = notes;

    updated['historial_saldos'] =
        (updated['historial_saldos'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> historial =
        updated['historial_saldos'] as Map<String, dynamic>;

    final DateTime now = DateTime.now();
    final DateTime prev = DateTime(now.year, now.month - 1, 1);

    historial['saldo_mes_anterior'] = start;
    historial['mes_anterior'] = '${ConfigUtils.monthNames[prev.month - 1]} ${prev.year}';
    historial['saldos_mensuales'] =
        (historial['saldos_mensuales'] as Map<String, dynamic>? ?? <String, dynamic>{});

    final Map<String, dynamic> record = ConfigUtils.ensureCurrentMonthRecord(updated);
    final List<dynamic> incomes = (record['ingresos_extra'] as List<dynamic>? ?? <dynamic>[]);
    record['saldo_inicial'] = start;
    record['saldo_final'] = current;
    record['diferencia'] = current - start;
    record['fecha_actualizacion'] = DateTime.now().toIso8601String();
    record['notas'] = notes;
    record['ingresos_extra'] = incomes;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Saldo actualizado' : 'No se pudo guardar')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        _syncFields(config);

        final Map<String, dynamic> saldo =
            (config['saldo_bancario'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final double current = ConfigUtils.toDouble(saldo['valor_actual']);
        final double start = ConfigUtils.currentMonthStartBalance(config);
        final String? updatedAt = saldo['ultima_actualizacion']?.toString();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Saldo bancario', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Text('Saldo inicio registrado: ${Formatters.money(start)}'),
                  Text('Saldo actual registrado: ${Formatters.money(current)}'),
                  Text(
                    'Ultima actualizacion: ${updatedAt == null ? 'Nunca' : updatedAt}',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _startController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Saldo inicio de mes (COP)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _currentController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Saldo actual en banco (COP)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notas',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _saveBalance(config),
                    icon: const Icon(Icons.save),
                    label: const Text('Guardar saldo'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
