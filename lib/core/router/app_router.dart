import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/cars/presentation/car_form_screen.dart';
import '../../features/cars/presentation/car_home_screen.dart';
import '../../features/cars/presentation/cars_list_screen.dart';
import '../../features/expenses/presentation/expense_form_screen.dart';
import '../../features/settings/presentation/data_policy_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/statistics/presentation/statistics_screen.dart';
import '../../features/expenses/presentation/expense_screen.dart';
import '../../features/maintenance/presentation/maintenance_form_screen.dart';
import '../../features/maintenance/presentation/maintenance_screen.dart';
import '../../shared/widgets/empty_state.dart';

final initialLocationProvider = Provider<String>((ref) => '/cars');

final routerProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(initialLocationProvider);

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'policy',
            builder: (context, state) => const DataPolicyScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/cars',
        builder: (context, state) => const CarsListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const CarFormScreen(),
          ),
          GoRoute(
            path: ':carId',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['carId'] ?? '');
              if (id == null) return const _UnknownRouteScreen();
              return CarHomeScreen(carId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['carId'] ?? '');
                  if (id == null) return const _UnknownRouteScreen();
                  return CarFormScreen(carId: id);
                },
              ),
              GoRoute(
                path: 'maintenance',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['carId'] ?? '');
                  if (id == null) return const _UnknownRouteScreen();
                  return MaintenanceScreen(carId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) {
                      final id = int.tryParse(
                        state.pathParameters['carId'] ?? '',
                      );
                      if (id == null) return const _UnknownRouteScreen();
                      return MaintenanceFormScreen(carId: id);
                    },
                  ),
                  GoRoute(
                    path: ':recordId',
                    builder: (context, state) {
                      final carId = int.tryParse(
                        state.pathParameters['carId'] ?? '',
                      );
                      final recordId = int.tryParse(
                        state.pathParameters['recordId'] ?? '',
                      );
                      if (carId == null || recordId == null) {
                        return const _UnknownRouteScreen();
                      }
                      return MaintenanceFormScreen(
                        carId: carId,
                        recordId: recordId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'expenses',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['carId'] ?? '');
                  if (id == null) return const _UnknownRouteScreen();
                  return ExpenseScreen(carId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) {
                      final id = int.tryParse(
                        state.pathParameters['carId'] ?? '',
                      );
                      if (id == null) return const _UnknownRouteScreen();
                      return ExpenseFormScreen(carId: id);
                    },
                  ),
                  GoRoute(
                    path: ':expenseId',
                    builder: (context, state) {
                      final carId = int.tryParse(
                        state.pathParameters['carId'] ?? '',
                      );
                      final expenseId = int.tryParse(
                        state.pathParameters['expenseId'] ?? '',
                      );
                      if (carId == null || expenseId == null) {
                        return const _UnknownRouteScreen();
                      }
                      return ExpenseFormScreen(
                        carId: carId,
                        expenseId: expenseId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'statistics',
                builder: (context, state) {
                  final id = int.tryParse(state.pathParameters['carId'] ?? '');
                  if (id == null) return const _UnknownRouteScreen();
                  return StatisticsScreen(carId: id);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const _UnknownRouteScreen(),
  );
});

class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EmptyState(
        icon: Icons.wrong_location_outlined,
        title: 'Страница не найдена',
        message: 'Такого раздела в приложении нет.',
        actionLabel: 'К автомобилям',
        onAction: () => context.go('/cars'),
      ),
    );
  }
}
