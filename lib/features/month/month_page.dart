import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class MonthPage extends ConsumerWidget {
  const MonthPage({super.key});

  Future<void> _closeCurrentMonth(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
  ) async {
    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    final Map<String, dynamic> current = ConfigUtils.ensureCurrentMonthRecord(updated);
    current['estado'] = 'cerrado';
    current['cerrado_en'] = DateTime.now().toIso8601String();
    current['saldo_final'] = ConfigUtils.toDouble(
      (updated['saldo_bancario'] as Map<String, dynamic>? ?? <String, dynamic>{})['valor_actual'],
    );

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Mes actual cerrado' : 'No se pudo guardar cierre')),
    );
  }

  Future<void> _createNextMonth(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
  ) async {
    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    updated['historial_saldos'] =
        (updated['historial_saldos'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> historial =
        updated['historial_saldos'] as Map<String, dynamic>;
    historial['saldos_mensuales'] =
        (historial['saldos_mensuales'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> mensual =
        historial['saldos_mensuales'] as Map<String, dynamic>;

    final String currentKey = ConfigUtils.currentMonthKey();
    final String nextKey = ConfigUtils.nextMonthKey();
    if (mensual.containsKey(nextKey)) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('El mes ${ConfigUtils.monthLabelFromKey(nextKey)} ya existe'),
        ),
      );
      return;
    }

    final Map<String, dynamic> currentRecord =
        (mensual[currentKey] as Map<String, dynamic>? ?? <String, dynamic>{});
    final double saldoFinalCurrent = ConfigUtils.toDouble(currentRecord['saldo_final']);
    final double bank = ConfigUtils.toDouble(
      (updated['saldo_bancario'] as Map<String, dynamic>? ?? <String, dynamic>{})['valor_actual'],
    );
    final double initial = saldoFinalCurrent > 0 ? saldoFinalCurrent : bank;

    mensual[nextKey] = <String, dynamic>{
      'saldo_inicial': initial,
      'saldo_final': initial,
      'diferencia': 0,
      'fecha_creacion': DateTime.now().toIso8601String(),
      'ingresos_extra': <Map<String, dynamic>>[],
      'estado': 'abierto',
      'origen': 'mobile',
    };
    historial['saldos_mensuales'] = mensual;
    historial['saldo_mes_anterior'] = initial;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Mes ${ConfigUtils.monthLabelFromKey(nextKey)} creado'
              : 'No se pudo crear el mes',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        final Map<String, dynamic> historial =
            (config['historial_saldos'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final Map<String, dynamic> mensual =
            (historial['saldos_mensuales'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final String currentKey = ConfigUtils.currentMonthKey();
        final String nextKey = ConfigUtils.nextMonthKey();

        final Map<String, dynamic> current =
            (mensual[currentKey] as Map<String, dynamic>? ?? <String, dynamic>{});
        final Map<String, dynamic>? next =
            mensual[nextKey] as Map<String, dynamic>?;

        final double saldoInicial = ConfigUtils.toDouble(current['saldo_inicial']);
        final double saldoFinal = ConfigUtils.toDouble(current['saldo_final']);
        final String estado = (current['estado'] ?? 'abierto').toString();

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
                      Text('Mes actual: ${ConfigUtils.monthLabelFromKey(currentKey)}'),
                      Text('Estado: $estado'),
                      Text('Saldo inicial: ${Formatters.money(saldoInicial)}'),
                      Text('Saldo final: ${Formatters.money(saldoFinal)}'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _closeCurrentMonth(context, ref, config),
                        icon: const Icon(Icons.lock_outline),
                        label: const Text('Cerrar mes actual'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Siguiente mes: ${ConfigUtils.monthLabelFromKey(nextKey)}'),
                      if (next == null)
                        const Text('Aun no existe en historial.')
                      else
                        Text(
                          'Ya creado con saldo inicial ${Formatters.money(ConfigUtils.toDouble(next['saldo_inicial']))}',
                        ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: next == null
                            ? () => _createNextMonth(context, ref, config)
                            : null,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Crear mes siguiente'),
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
