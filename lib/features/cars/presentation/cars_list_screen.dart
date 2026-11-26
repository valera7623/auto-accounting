import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../../settings/data/models/app_settings.dart';
import '../data/models/car.dart';

class CarsListScreen extends ConsumerWidget {
  const CarsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cars = ref.watch(carsProvider);
    final selectedId = ref.watch(appSettingsProvider).value?.selectedCarId;
    final unit = ref.watch(distanceUnitProvider);

    return Scaffold(
      body: cars.when(
        data: (items) =>
            _CarsBody(cars: items, selectedId: selectedId, unit: unit),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось открыть гараж',
          message: '$error',
        ),
      ),
      floatingActionButton: cars.maybeWhen(
        data: (items) => items.isEmpty
            ? null
            : FloatingActionButton.extended(
                onPressed: () => context.push('/cars/new'),
                icon: const Icon(Icons.add),
                label: const Text('Добавить'),
              ),
        orElse: () => null,
      ),
    );
  }
}

class _CarsBody extends ConsumerWidget {
  const _CarsBody({
    required this.cars,
    required this.selectedId,
    required this.unit,
  });

  final List<Car> cars;
  final int? selectedId;
  final DistanceUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: const Text('Авто-учёт'),
          actions: [
            IconButton(
              tooltip: 'Настройки',
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        if (cars.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.garage_outlined,
              title: 'Пока нет автомобилей',
              message: 'Добавьте машину, чтобы вести пробег, обслуживание и расходы.',
              actionLabel: 'Добавить автомобиль',
              onAction: () => context.push('/cars/new'),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
            sliver: SliverList.separated(
              itemCount: cars.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final car = cars[index];
                return _CarCard(
                  car: car,
                  unit: unit,
                  selected: car.id == selectedId,
                  onOpen: () async {
                    await ref
                        .read(settingsRepositoryProvider)
                        .selectCar(car.id);
                    if (context.mounted) context.push('/cars/${car.id}');
                  },
                  onEdit: () => context.push('/cars/${car.id}/edit'),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CarCard extends StatelessWidget {
  const _CarCard({
    required this.car,
    required this.unit,
    required this.selected,
    required this.onOpen,
    required this.onEdit,
  });

  final Car car;
  final DistanceUnit unit;
  final bool selected;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plate = car.licensePlate;

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: StoredPhoto(relativePath: car.photoPath),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(car.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          plate == null
                              ? '${car.year}'
                              : '${car.year} · $plate',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.speed, size: 18, color: scheme.primary),
                            const SizedBox(width: 6),
                            Text(formatMileage(car.mileageKm, unit: unit)),
                            if (selected) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Выбран',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.onSecondaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Изменить',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
