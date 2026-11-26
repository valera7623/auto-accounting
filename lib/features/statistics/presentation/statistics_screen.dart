import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../expenses/data/models/expense.dart';
import '../domain/year_expense_report.dart';

const _shortMonths = [
  'янв',
  'фев',
  'мар',
  'апр',
  'май',
  'июн',
  'июл',
  'авг',
  'сен',
  'окт',
  'ноя',
  'дек',
];

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key, required this.carId});

  final int carId;

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  int? _year;

  @override
  Widget build(BuildContext context) {
    final expenses = ref.watch(expensesByCarProvider(widget.carId));
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: expenses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Не удалось построить статистику',
          message: '$error',
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'Пока нет статистики',
              message:
                  'График и категории появятся после первой записи расхода.',
              actionLabel: 'Добавить расход',
              onAction: () =>
                  context.push('/cars/${widget.carId}/expenses/new'),
            );
          }
          final years = expenseYears(items, currentYear: now.year);
          final year = years.contains(_year) ? _year! : now.year;
          final report = buildYearExpenseReport(expenses: items, year: year);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final value in years)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('$value'),
                          selected: value == year,
                          onSelected: (_) => setState(() => _year = value),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'За $year год',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                formatMoney(report.totalMinor),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                report.averageFuelLPer100Km == null
                    ? 'Средний расход: нужны две заправки с пробегом и литрами'
                    : 'Средний расход за год: ${formatFuelConsumption(report.averageFuelLPer100Km, unit: ref.watch(distanceUnitProvider))}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'По месяцам',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (report.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('В этом году расходов пока нет'),
                )
              else
                SizedBox(height: 240, child: _MonthlyChart(report: report)),
              const SizedBox(height: 24),
              Text(
                'По категориям',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (report.categories.isEmpty)
                const Text('Категории появятся после первой записи')
              else
                for (final category in report.categories) ...[
                  _CategoryRow(
                    category: category,
                    totalMinor: report.totalMinor,
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.report});

  final YearExpenseReport report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxRubles = report.months
        .map((month) => month.amountMinor / 100)
        .reduce(math.max);
    final maxY = maxRubles <= 0 ? 1.0 : maxRubles * 1.25;

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        barTouchData: BarTouchData(enabled: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(
                  _compactRubles(value),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index > 11 || (value - index).abs() > 0.01) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    _shortMonths[index],
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var index = 0; index < report.months.length; index++)
            BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: report.months[index].amountMinor / 100,
                  color: scheme.primary,
                  width: 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.totalMinor});

  final CategoryExpense category;
  final int totalMinor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final share = category.shareOf(totalMinor);
    final percent = (share * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_icon(category.category), color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.category.label,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  formatMoney(category.amountMinor),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$percent% от года',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _compactRubles(double rubles) {
  if (rubles >= 1000) {
    return '${(rubles / 1000).toStringAsFixed(rubles >= 10000 ? 0 : 1)} тыс.';
  }
  return rubles.round().toString();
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
