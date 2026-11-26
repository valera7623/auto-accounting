import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../../reminders/data/models/reminder.dart';
import '../../reminders/domain/reminder_schedule.dart';
import '../../reminders/presentation/reminder_text.dart';
import '../../settings/data/models/app_settings.dart';
import '../data/models/maintenance_record.dart';

class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({super.key, required this.carId});

  final int carId;

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen> {
  MaintenanceType? _type;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(maintenanceByCarProvider(widget.carId));
    final reminders = ref.watch(remindersByCarProvider(widget.carId));
    final car = ref.watch(carProvider(widget.carId)).value;
    final mileage = car?.mileageKm ?? 0;
    final unit = ref.watch(distanceUnitProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Обслуживание')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/cars/${widget.carId}/maintenance/new'),
        icon: const Icon(Icons.add),
        label: const Text('Запись'),
      ),
      body: records.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось открыть историю',
          message: '$error',
        ),
        data: (items) {
          final active =
              (reminders.value ?? const <Reminder>[])
                  .where((reminder) => !reminder.isCompleted)
                  .toList()
                ..sort(
                  (a, b) =>
                      reminderUrgency(
                        a,
                        mileageKm: mileage,
                        now: DateTime.now(),
                      ).compareTo(
                        reminderUrgency(
                          b,
                          mileageKm: mileage,
                          now: DateTime.now(),
                        ),
                      ),
                );
          final reminderByRecord = {
            for (final reminder in reminders.value ?? const <Reminder>[])
              if (reminder.maintenanceRecordId != null)
                reminder.maintenanceRecordId!: reminder,
          };

          if (items.isEmpty && active.isEmpty) {
            return EmptyState(
              icon: Icons.build_outlined,
              title: 'Пока нет записей',
              message: 'Добавьте замену масла, фильтров, колодок или ТО.',
              actionLabel: 'Добавить запись',
              onAction: () =>
                  context.push('/cars/${widget.carId}/maintenance/new'),
            );
          }

          final visible = _type == null
              ? items
              : items.where((record) => record.type == _type).toList();
          final types = items.map((record) => record.type).toSet().toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
            children: [
              if (active.isNotEmpty) ...[
                Text(
                  'Активные напоминания',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final reminder in active) ...[
                  _ReminderTile(
                    reminder: reminder,
                    mileageKm: mileage,
                    unit: unit,
                    onComplete: () => _complete(reminder.id),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
              ],
              Text('История', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Все'),
                        selected: _type == null,
                        onSelected: (_) => setState(() => _type = null),
                      ),
                    ),
                    for (final type in types)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(type.label),
                          selected: _type == type,
                          onSelected: (_) => setState(() => _type = type),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('В этой категории записей нет'),
                )
              else
                ..._sections(visible, reminderByRecord, mileage, unit),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _sections(
    List<MaintenanceRecord> records,
    Map<int, Reminder> reminderByRecord,
    int mileage,
    DistanceUnit unit,
  ) {
    final grouped = <MaintenanceType, List<MaintenanceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.type, () => []).add(record);
    }
    final types = grouped.keys.toList()
      ..sort(
        (a, b) => grouped[b]!.first.date.compareTo(grouped[a]!.first.date),
      );

    return [
      for (final type in types) ...[
        if (_type == null) ...[
          const SizedBox(height: 8),
          Text(type.label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
        ],
        for (final record in grouped[type]!) ...[
          _RecordCard(
            record: record,
            reminder: reminderByRecord[record.id],
            mileageKm: mileage,
            unit: unit,
            onOpen: () =>
                context.push('/cars/${widget.carId}/maintenance/${record.id}'),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }

  Future<void> _complete(int reminderId) async {
    await ref.read(maintenanceLogProvider).completeReminder(reminderId);
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.mileageKm,
    required this.unit,
    required this.onComplete,
  });

  final Reminder reminder;
  final int mileageKm;
  final DistanceUnit unit;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final countdown = reminderCountdown(
      reminder,
      mileageKm: mileageKm,
      now: DateTime.now(),
      unit: unit,
    );
    final overdue =
        countdown.startsWith('просрочено') ||
        countdown == 'пора выполнить' ||
        countdown == 'сегодня';

    return Card(
      child: ListTile(
        leading: Icon(
          reminder.kind == ReminderKind.mileage
              ? Icons.speed
              : Icons.event_outlined,
          color: overdue ? scheme.error : scheme.primary,
        ),
        title: Text(reminder.title),
        subtitle: Text(countdown),
        trailing: TextButton(
          onPressed: onComplete,
          child: const Text('Готово'),
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.reminder,
    required this.mileageKm,
    required this.unit,
    required this.onOpen,
  });

  final MaintenanceRecord record;
  final Reminder? reminder;
  final int mileageKm;
  final DistanceUnit unit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = reminder != null && !reminder!.isCompleted;

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${formatDayMonthYear(record.date)} · ${formatMileage(record.mileageKm, unit: unit)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(formatMoney(record.costMinor)),
                    if (record.comment != null &&
                        record.comment!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        record.comment!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (active) ...[
                      const SizedBox(height: 6),
                      Text(
                        reminderCountdown(
                          reminder!,
                          mileageKm: mileageKm,
                          now: DateTime.now(),
                          unit: unit,
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (record.receiptPhotoPath != null) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: StoredPhoto(
                      relativePath: record.receiptPhotoPath,
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
