import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/format/distance.dart';
import '../../../shared/media/photo_storage.dart';
import '../../settings/data/models/app_settings.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../../reminders/presentation/reminder_text.dart';
import '../domain/car_summary.dart';
import 'car_delete_dialog.dart';

class CarHomeScreen extends ConsumerWidget {
  const CarHomeScreen({super.key, required this.carId});

  final int carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(carSummaryProvider(carId));

    return summary.when(
      data: (value) {
        if (value == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Авто-учёт')),
            body: EmptyState(
              icon: Icons.no_crash_outlined,
              title: 'Автомобиль не найден',
              message: 'Возможно, карточка была удалена.',
              actionLabel: 'К списку',
              onAction: () => context.go('/cars'),
            ),
          );
        }
        return _CarDashboard(summary: value);
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Авто-учёт')),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось открыть автомобиль',
          message: '$error',
          actionLabel: 'К списку',
          onAction: () => context.go('/cars'),
        ),
      ),
    );
  }
}

class _CarDashboard extends ConsumerWidget {
  const _CarDashboard({required this.summary});

  final CarSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final car = summary.car;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plate = car.licensePlate;
    final last = summary.lastMaintenance;
    final reminder = summary.nextReminder;
    final monthName = formatMonthName(summary.asOf);
    final unit = ref.watch(distanceUnitProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Авто-учёт'),
        actions: [
          IconButton(
            tooltip: 'Все автомобили',
            onPressed: () => context.go('/cars'),
            icon: const Icon(Icons.garage_outlined),
          ),
          IconButton(
            tooltip: 'Настройки',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'Изменить',
            onPressed: () => context.push('/cars/${car.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Удалить автомобиль',
            onPressed: () => _confirmDelete(context, ref),
            icon: Icon(Icons.delete_outline, color: scheme.error),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: StoredPhoto(relativePath: car.photoPath),
            ),
          ),
          const SizedBox(height: 16),
          Text(car.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            plate == null ? '${car.year}' : '${car.year} · $plate',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Текущий пробег',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMileage(car.mileageKm, unit: unit),
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _updateMileage(context, ref),
                      icon: const Icon(Icons.speed_outlined),
                      label: const Text('Обновить пробег'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () =>
                          context.push('/cars/${car.id}/maintenance'),
                      icon: const Icon(Icons.build_outlined),
                      label: const Text('Обслуживание'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () => context.push('/cars/${car.id}/expenses'),
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Расходы'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () =>
                          context.push('/cars/${car.id}/statistics'),
                      icon: const Icon(Icons.bar_chart_outlined),
                      label: const Text('Статистика'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Сводка', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 520;
              final tileWidth = twoColumns
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              final tiles = [
                MetricCard(
                  icon: Icons.payments_outlined,
                  label: 'Расходы за $monthName',
                  value: formatMoney(summary.monthExpenseMinor),
                  detail: 'топливо, мойка, запчасти и прочее',
                  onTap: () => context.push('/cars/${car.id}/expenses'),
                ),
                MetricCard(
                  icon: Icons.calendar_month_outlined,
                  label: 'Расходы за ${summary.asOf.year} год',
                  value: formatMoney(summary.yearExpenseMinor),
                  onTap: () => context.push('/cars/${car.id}/statistics'),
                ),
                MetricCard(
                  icon: Icons.build_outlined,
                  label: 'Последнее обслуживание',
                  value: last?.title ?? 'Нет записей',
                  detail: last == null
                      ? 'История пока пуста'
                      : '${formatDayMonthYear(last.date)} · ${formatMileage(last.mileageKm, unit: unit)}',
                  onTap: () => context.push('/cars/${car.id}/maintenance'),
                ),
                MetricCard(
                  icon: Icons.notifications_outlined,
                  label: 'Ближайшее напоминание',
                  value: reminder == null
                      ? 'Нет активных'
                      : _reminderDetail(summary, unit),
                  detail: reminder == null
                      ? 'По пробегу и по дате'
                      : reminder.title,
                  onTap: () => context.push('/cars/${car.id}/maintenance'),
                ),
                MetricCard(
                  icon: Icons.local_gas_station_outlined,
                  label: 'Средний расход',
                  value: formatFuelConsumption(
                    summary.averageFuelLPer100Km,
                    unit: unit,
                  ),
                  detail: summary.averageFuelLPer100Km == null
                      ? 'Нужны две заправки с пробегом и литрами'
                      : 'по заправкам',
                  onTap: () => context.push('/cars/${car.id}/statistics'),
                ),
              ];

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final tile in tiles)
                    SizedBox(width: tileWidth, child: tile),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _reminderDetail(CarSummary summary, DistanceUnit unit) {
    final reminder = summary.nextReminder!;
    final countdown = reminderCountdown(
      reminder,
      mileageKm: summary.car.mileageKm,
      now: summary.asOf,
      unit: unit,
    );
    final extra = summary.activeReminderCount - 1;
    if (extra > 0) return '$countdown · ещё $extra';
    return countdown;
  }

  Future<void> _updateMileage(BuildContext context, WidgetRef ref) async {
    final next = await showDialog<int>(
      context: context,
      builder: (context) => _MileageDialog(
        initialKilometers: summary.car.mileageKm,
        unit: ref.read(distanceUnitProvider),
      ),
    );
    if (next == null || !context.mounted) return;
    try {
      await ref.read(carRepositoryProvider).updateMileage(summary.car.id, next);
      await ref.read(mileageAlertsProvider).publishForCar(summary.car.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обновить пробег')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmDeleteCar(context);
    if (!confirmed || !context.mounted) return;

    final id = summary.car.id;
    try {
      final records = ref.read(maintenanceRepositoryProvider).readByCar(id);
      final expenses = ref.read(expenseRepositoryProvider).readByCar(id);
      final reminders = ref.read(reminderRepositoryProvider).readByCar(id);
      final photo = await ref.read(carRepositoryProvider).delete(id);
      final storage = ref.read(photoStorageProvider);
      final notifications = ref.read(reminderNotificationsProvider);
      await storage.delete(photo);
      for (final record in records) {
        await storage.delete(record.receiptPhotoPath);
      }
      for (final expense in expenses) {
        await storage.delete(expense.receiptPhotoPath);
      }
      for (final reminder in reminders) {
        final notificationId = reminder.notificationId;
        if (notificationId != null) await notifications.cancel(notificationId);
      }
      if (!context.mounted) return;
      context.go('/cars');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить автомобиль')),
      );
    }
  }
}

class _MileageDialog extends StatefulWidget {
  const _MileageDialog({required this.initialKilometers, required this.unit});

  final int initialKilometers;
  final DistanceUnit unit;

  @override
  State<_MileageDialog> createState() => _MileageDialogState();
}

class _MileageDialogState extends State<_MileageDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: distanceFieldText(widget.initialKilometers, widget.unit),
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Текущий пробег'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(
          labelText: 'Пробег',
          suffixText: distanceSuffix(widget.unit),
          errorText: _error,
          helperText: 'Можно указать меньшее значение, если пробег был введён с ошибкой',
          helperMaxLines: 2,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }

  void _submit() {
    final parsed = parseDistanceField(_controller.text, widget.unit);
    if (parsed.invalid || parsed.kilometers == null) {
      setState(() => _error = 'Укажите пробег');
      return;
    }
    Navigator.pop(context, parsed.kilometers);
  }
}
