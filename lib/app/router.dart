import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/bank_balance/bank_balance_page.dart';
import '../features/bot/bot_page.dart';
import '../features/cash_flows/cash_flows_page.dart';
import '../features/categories/categories_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/debts/debts_page.dart';
import '../features/fixed_expenses/fixed_expenses_page.dart';
import '../features/month/month_page.dart';
import '../features/salary/salary_page.dart';
import '../features/sync/sync_page.dart';
import '../widgets/app_shell.dart';

class AppRoutes {
  static const dashboard = '/dashboard';
  static const salary = '/salary';
  static const bankBalance = '/bank-balance';
  static const fixedExpenses = '/fixed-expenses';
  static const debts = '/debts';
  static const categories = '/categories';
  static const cashFlows = '/cash-flows';
  static const month = '/month';
  static const sync = '/sync';
  static const bot = '/bot';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.dashboard,
            title: 'Dashboard',
            child: DashboardPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.salary,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.salary,
            title: 'Mi Sueldo',
            child: SalaryPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bankBalance,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.bankBalance,
            title: 'Saldo Bancario',
            child: BankBalancePage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.fixedExpenses,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.fixedExpenses,
            title: 'Gastos Fijos',
            child: FixedExpensesPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.debts,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.debts,
            title: 'Deudas',
            child: DebtsPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.categories,
            title: 'Categorias',
            child: CategoriesPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cashFlows,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.cashFlows,
            title: 'Retiros y MOVII',
            child: CashFlowsPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.month,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.month,
            title: 'Gestion Mensual',
            child: MonthPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.sync,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.sync,
            title: 'Sincronizacion',
            child: SyncPage(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bot,
        builder: (BuildContext context, GoRouterState state) {
          return const AppShell(
            currentPath: AppRoutes.bot,
            title: 'Bot de Gastos',
            child: BotPage(),
          );
        },
      ),
    ],
  );
});
