import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/config_utils.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/config_async_view.dart';
import '../shared/config_controller.dart';

class CashFlowsPage extends ConsumerWidget {
  const CashFlowsPage({super.key});

  Future<void> _toggle({
    required BuildContext context,
    required WidgetRef ref,
    required Map<String, dynamic> config,
    required String listKey,
    required String itemId,
    required bool value,
  }) async {
    final Map<String, dynamic> updated = ConfigUtils.deepCopy(config);
    updated['flujos_efectivo'] =
        (updated['flujos_efectivo'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final Map<String, dynamic> flows = updated['flujos_efectivo'] as Map<String, dynamic>;
    final List<String> list =
        (flows[listKey] as List<dynamic>? ?? <dynamic>[]).whereType<String>().toList();

    if (value) {
      if (!list.contains(itemId)) {
        list.add(itemId);
      }
    } else {
      list.remove(itemId);
    }
    flows[listKey] = list;
    flows['actualizado_en'] = DateTime.now().toIso8601String();
    updated['flujos_efectivo'] = flows;

    final bool ok =
        await ref.read(appConfigControllerProvider.notifier).replaceAndSave(updated);
    if (!context.mounted || ok) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo guardar seleccion')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConfigAsyncView(
      builder: (BuildContext context, WidgetRef ref, Map<String, dynamic> config) {
        final Map<String, Map<String, dynamic>> commitments =
            ConfigUtils.commitmentsById(config);
        final Map<String, dynamic> flows =
            (config['flujos_efectivo'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final List<String> retiro =
            (flows['retiro_efectivo_items'] as List<dynamic>? ?? <dynamic>[])
                .whereType<String>()
                .toList();
        final List<String> movii =
            (flows['movii_items'] as List<dynamic>? ?? <dynamic>[])
                .whereType<String>()
                .toList();

        final double totalRetiro = ConfigUtils.flowTotal(config, 'retiro_efectivo_items');
        final double totalMovii = ConfigUtils.flowTotal(config, 'movii_items');

        final List<Map<String, dynamic>> items = commitments.values.toList()
          ..sort((Map<String, dynamic> a, Map<String, dynamic> b) {
            return (a['concepto'] ?? '').toString().compareTo(
                  (b['concepto'] ?? '').toString(),
                );
          });

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Selecciona items para cada flujo',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay gastos/deudas configurados para seleccionar.'),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool compact = constraints.maxWidth < 900;
                    final Widget retiroCard = _FlowCard(
                      title: 'Retiro en efectivo',
                      total: totalRetiro,
                      items: items,
                      selectedIds: retiro.toSet(),
                      onChanged: (String id, bool selected) => _toggle(
                        context: context,
                        ref: ref,
                        config: config,
                        listKey: 'retiro_efectivo_items',
                        itemId: id,
                        value: selected,
                      ),
                    );
                    final Widget moviiCard = _FlowCard(
                      title: 'Recarga MOVII',
                      total: totalMovii,
                      items: items,
                      selectedIds: movii.toSet(),
                      onChanged: (String id, bool selected) => _toggle(
                        context: context,
                        ref: ref,
                        config: config,
                        listKey: 'movii_items',
                        itemId: id,
                        value: selected,
                      ),
                    );

                    if (compact) {
                      return Column(
                        children: <Widget>[
                          retiroCard,
                          const SizedBox(height: 12),
                          moviiCard,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: retiroCard),
                        const SizedBox(width: 12),
                        Expanded(child: moviiCard),
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({
    required this.title,
    required this.total,
    required this.items,
    required this.selectedIds,
    required this.onChanged,
  });

  final String title;
  final double total;
  final List<Map<String, dynamic>> items;
  final Set<String> selectedIds;
  final void Function(String id, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('Total: ${Formatters.money(total)}'),
            const SizedBox(height: 8),
            ...items.map((Map<String, dynamic> item) {
              final String id = item['id']?.toString() ?? '';
              final bool selected = selectedIds.contains(id);
              final String label = '${item['concepto']} (${item['tipo']})';
              final String amount = Formatters.money(ConfigUtils.toDouble(item['valor']));
              return CheckboxListTile(
                value: selected,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                subtitle: Text(amount),
                onChanged: (bool? value) => onChanged(id, value ?? false),
              );
            }),
          ],
        ),
      ),
    );
  }
}
