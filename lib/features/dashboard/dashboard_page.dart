import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        final double sueldo = ConfigUtils.toDouble(
          (config['sueldo'] as Map<String, dynamic>?)?['valor_fijo'],
        );
        final double ingresosExtra = ConfigUtils.totalExtraIncome(config);
        final double ingresoTotal = sueldo + ingresosExtra;
        final double gastosFijos = ConfigUtils.totalFixedExpenses(config);
        final double deudas = ConfigUtils.totalDebts(config);
        final double ahorroDisponible = ingresoTotal - gastosFijos - deudas;
        final double saldoBanco = ConfigUtils.toDouble(
          (config['saldo_bancario'] as Map<String, dynamic>?)?['valor_actual'],
        );
        final double presupuestoVariables =
            ConfigUtils.toDouble(config['presupuesto_variables']);
        final double retiroTotal =
            ConfigUtils.flowTotal(config, 'retiro_efectivo_items');
        final double moviiTotal = ConfigUtils.flowTotal(config, 'movii_items');
        final int categorias =
            (config['categorias_gastos'] as List<dynamic>? ?? <dynamic>[]).length;

        final double saldoInicioMes = ConfigUtils.currentMonthStartBalance(config);
        final double saldoProyectado = saldoInicioMes + ingresoTotal - gastosFijos - deudas;
        final double diferencia = saldoBanco - saldoProyectado;

        final List<Map<String, dynamic>> proximos =
            ConfigUtils.upcomingItems(config).take(8).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  _MetricCard(label: 'Sueldo', value: Formatters.money(sueldo)),
                  _MetricCard(
                    label: 'Ingresos extra',
                    value: Formatters.money(ingresosExtra),
                  ),
                  _MetricCard(
                    label: 'Ingreso total mes',
                    value: Formatters.money(ingresoTotal),
                  ),
                  _MetricCard(
                    label: 'Gastos fijos',
                    value: Formatters.money(gastosFijos),
                  ),
                  _MetricCard(label: 'Deudas', value: Formatters.money(deudas)),
                  _MetricCard(
                    label: 'Ahorro disponible',
                    value: Formatters.money(ahorroDisponible),
                    highlighted: true,
                  ),
                  _MetricCard(
                    label: 'Presupuesto variables',
                    value: Formatters.money(presupuestoVariables),
                  ),
                  _MetricCard(
                    label: 'Retiro efectivo',
                    value: Formatters.money(retiroTotal),
                  ),
                  _MetricCard(
                    label: 'Recarga MOVII',
                    value: Formatters.money(moviiTotal),
                  ),
                  _MetricCard(
                    label: 'Saldo banco',
                    value: Formatters.money(saldoBanco),
                  ),
                  _MetricCard(label: 'Categorias', value: '$categorias'),
                  _MetricCard(
                    label: 'Diferencia real vs proyectado',
                    value: Formatters.money(diferencia),
                    trend: diferencia > 0 ? Trend.up : (diferencia < 0 ? Trend.down : Trend.neutral),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Proximos pagos',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (proximos.isEmpty)
                        const Text('No hay gastos fijos ni deudas configuradas.')
                      else
                        ...proximos.map((Map<String, dynamic> item) {
                          final int dia = ConfigUtils.toInt(item['dia_cargo']);
                          final String frecuencia = (item['frecuencia'] ?? '').toString();
                          final String fechaTxt =
                              dia > 0 ? 'Dia $dia' : (frecuencia.isEmpty ? '-' : frecuencia);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text('${item['nombre']} (${item['tipo']})'),
                            subtitle: Text(fechaTxt),
                            trailing: Text(
                              Formatters.money(ConfigUtils.toDouble(item['valor'])),
                            ),
                          );
                        }),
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

enum Trend { up, down, neutral }

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    this.highlighted = false,
    this.trend = Trend.neutral,
  });

  final String label;
  final String value;
  final bool highlighted;
  final Trend trend;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color bg = highlighted ? colors.primaryContainer : colors.surfaceVariant;
    IconData icon = Icons.remove;
    Color iconColor = colors.onSurfaceVariant;
    if (trend == Trend.up) {
      icon = Icons.arrow_upward;
      iconColor = Colors.green;
    } else if (trend == Trend.down) {
      icon = Icons.arrow_downward;
      iconColor = Colors.red;
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 280),
      child: Card(
        color: bg,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      value,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  if (trend != Trend.neutral)
                    Icon(
                      icon,
                      color: iconColor,
                      size: 18,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
