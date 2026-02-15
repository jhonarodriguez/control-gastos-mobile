import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/router.dart';
import '../features/shared/config_controller.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    required this.currentPath,
    required this.title,
    required this.child,
    super.key,
  });

  final String currentPath;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: <Widget>[
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await ref.read(appConfigControllerProvider.notifier).reload();
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Configuracion recargada')),
              );
            },
          ),
          IconButton(
            tooltip: 'Guardar',
            icon: const Icon(Icons.save),
            onPressed: () async {
              final ok = await ref
                  .read(appConfigControllerProvider.notifier)
                  .saveCurrent();
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      ok ? 'Configuracion guardada' : 'No se pudo guardar'),
                ),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              const ListTile(
                title: Text(
                  'Control Gastos',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Funcionalidad actual'),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  children: _items.map((NavItem item) {
                    return ListTile(
                      selected: currentPath == item.path,
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () {
                        Navigator.of(context).pop();
                        if (currentPath == item.path) {
                          return;
                        }
                        context.go(item.path);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(child: child),
    );
  }
}

class NavItem {
  const NavItem(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

const List<NavItem> _items = <NavItem>[
  NavItem(AppRoutes.dashboard, 'Dashboard', Icons.dashboard_outlined),
  NavItem(AppRoutes.salary, 'Mi Sueldo', Icons.attach_money),
  NavItem(AppRoutes.bankBalance, 'Saldo Bancario', Icons.account_balance),
  NavItem(AppRoutes.fixedExpenses, 'Gastos Fijos', Icons.receipt_long_outlined),
  NavItem(AppRoutes.debts, 'Deudas', Icons.credit_card_outlined),
  NavItem(AppRoutes.categories, 'Categorias', Icons.sell_outlined),
  NavItem(AppRoutes.cashFlows, 'Retiros y MOVII', Icons.currency_exchange),
  NavItem(AppRoutes.month, 'Gestion Mensual', Icons.calendar_month_outlined),
  NavItem(AppRoutes.sync, 'Sincronizacion', Icons.sync_outlined),
  NavItem(AppRoutes.bot, 'Bot', Icons.chat_bubble_outline),
];
