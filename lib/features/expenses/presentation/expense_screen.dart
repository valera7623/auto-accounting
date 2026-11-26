import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../../statistics/domain/fuel_consumption.dart';
import '../../settings/data/models/app_settings.dart';
import '../data/models/expense.dart';

class ExpenseScreen extends ConsumerStatefulWidget {
  const ExpenseScreen({super.key, required this.carId});

  final int carId;

  @override
  ConsumerState<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  ExpenseCategory? _category;

  @override
  Widget build(BuildContext context) {
    final expenses = ref.watch(expensesByCarProvider(widget.carId));

    return Scaffold(
      appBar: AppBar(title: const Text('Расходы')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/cars/${widget.carId}/expenses/new'),
        icon: const Icon(Icons.add),
        label: const Text('Расход'),
      ),
      body: expenses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось открыть расходы',
          message: '$error',
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.payments_outlined,
              title: 'Пока нет расходов',
              message:
                  'Добавьте заправку, мойку, парковку, штраф или запчасти.',
              actionLabel: 'Добавить расход',
              onAction: () =>
                  context.push('/cars/${widget.carId}/expenses/new'),
            );
          }

          final unit = ref.watch(distanceUnitProvider);
          final now = DateTime.now();
          final monthTotal = items
              .where((expense) => _sameMonth(expense.date, now))
              .fold<int>(0, (sum, expense) => sum + expense.amountMinor);
          final yearTotal = items
              .where((expense) => expense.date.toLocal().year == now.year)
              .fold<int>(0, (sum, expense) => sum + expense.amountMinor);
          final visible = _category == null
              ? items
              : items
                    .where((expense) => expense.category == _category)
                    .toList();
          final categories = items
              .map((expense) => expense.category)
              .toSet()
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
            children: [
              _Totals(
                monthLabel: 'За ${formatMonthName(now)}',
                monthTotal: monthTotal,
                yearLabel: 'За ${now.year} год',
                yearTotal: yearTotal,
                fuel: formatFuelConsumption(
                  averageFuelConsumption(items),
                  unit: unit,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Все'),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category.label),
                          selected: _category == category,
                          onSelected: (_) =>
                              setState(() => _category = category),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('В этой категории расходов нет'),
                )
              else
                ..._sections(visible, unit),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _sections(List<Expense> expenses, DistanceUnit unit) {
    final grouped = <ExpenseCategory, List<Expense>>{};
    for (final expense in expenses) {
      grouped.putIfAbsent(expense.category, () => []).add(expense);
    }
    final categories = grouped.keys.toList()
      ..sort(
        (a, b) => grouped[b]!.first.date.compareTo(grouped[a]!.first.date),
      );

    return [
      for (final category in categories) ...[
        if (_category == null) ...[
          const SizedBox(height: 8),
          Text(category.label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
        ],
        for (final expense in grouped[category]!) ...[
          _ExpenseCard(
            expense: expense,
            unit: unit,
            onOpen: () =>
                context.push('/cars/${widget.carId}/expenses/${expense.id}'),
          ),
          const SizedBox(height: 8),
        ],
      ],
    ];
  }
}

class _Totals extends StatelessWidget {
  const _Totals({
    required this.monthLabel,
    required this.monthTotal,
    required this.yearLabel,
    required this.yearTotal,
    required this.fuel,
  });

  final String monthLabel;
  final int monthTotal;
  final String yearLabel;
  final int yearTotal;
  final String fuel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Total(
                    label: monthLabel,
                    value: formatMoney(monthTotal),
                  ),
                ),
                Expanded(
                  child: _Total(
                    label: yearLabel,
                    value: formatMoney(yearTotal),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Средний расход $fuel',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.titleLarge),
      ],
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({
    required this.expense,
    required this.unit,
    required this.onOpen,
  });

  final Expense expense;
  final DistanceUnit unit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final details = <String>[
      formatDayMonthYear(expense.date),
      if (expense.mileageKm != null)
        formatMileage(expense.mileageKm!, unit: unit),
      if (expense.liters != null) formatLiters(expense.liters!),
    ];

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_icon(expense.category), color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.category.label,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      details.join(' · '),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(formatMoney(expense.amountMinor)),
                    if (expense.comment != null &&
                        expense.comment!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        expense.comment!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (expense.receiptPhotoPath != null) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: StoredPhoto(
                      relativePath: expense.receiptPhotoPath,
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

IconData _icon(ExpenseCategory category) {
  return switch (category) {
    ExpenseCategory.fuel => Icons.local_gas_station_outlined,
    ExpenseCategory.wash => Icons.local_car_wash_outlined,
    ExpenseCategory.parking => Icons.local_parking_outlined,
    ExpenseCategory.fine => Icons.gavel_outlined,
    ExpenseCategory.parts => Icons.hardware_outlined,
    ExpenseCategory.other => Icons.more_horiz,
  };
}

bool _sameMonth(DateTime value, DateTime now) {
  final local = value.toLocal();
  return local.year == now.year && local.month == now.month;
}
