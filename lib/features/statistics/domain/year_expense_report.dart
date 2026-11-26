import '../../expenses/data/models/expense.dart';
import 'fuel_consumption.dart';

/// Сумма расходов одного месяца.
class MonthExpense {
  const MonthExpense({required this.month, required this.amountMinor});

  final DateTime month;
  final int amountMinor;
}

/// Сумма расходов одной категории за год.
class CategoryExpense {
  const CategoryExpense({required this.category, required this.amountMinor});

  final ExpenseCategory category;
  final int amountMinor;

  double shareOf(int totalMinor) {
    if (totalMinor <= 0) return 0;
    return amountMinor / totalMinor;
  }
}

/// Расходы выбранного года: 12 месяцев и категории по убыванию суммы.
class YearExpenseReport {
  const YearExpenseReport({
    required this.year,
    required this.months,
    required this.categories,
    required this.totalMinor,
    required this.averageFuelLPer100Km,
  });

  final int year;
  final List<MonthExpense> months;
  final List<CategoryExpense> categories;
  final int totalMinor;
  final double? averageFuelLPer100Km;

  bool get isEmpty => totalMinor == 0;
}

YearExpenseReport buildYearExpenseReport({
  required List<Expense> expenses,
  required int year,
}) {
  final months = List<MonthExpense>.generate(12, (index) {
    final monthNumber = index + 1;
    final amount = expenses
        .where((expense) {
          final date = expense.date.toLocal();
          return date.year == year && date.month == monthNumber;
        })
        .fold<int>(0, (sum, expense) => sum + expense.amountMinor);
    return MonthExpense(
      month: DateTime(year, monthNumber),
      amountMinor: amount,
    );
  });

  final totals = <ExpenseCategory, int>{};
  final yearExpenses = <Expense>[];
  for (final expense in expenses) {
    if (expense.date.toLocal().year != year) continue;
    yearExpenses.add(expense);
    totals[expense.category] =
        (totals[expense.category] ?? 0) + expense.amountMinor;
  }

  final categories = [
    for (final entry in totals.entries)
      if (entry.value > 0)
        CategoryExpense(category: entry.key, amountMinor: entry.value),
  ]..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

  return YearExpenseReport(
    year: year,
    months: months,
    categories: categories,
    totalMinor: months.fold(0, (sum, month) => sum + month.amountMinor),
    averageFuelLPer100Km: averageFuelConsumption(yearExpenses),
  );
}

/// Годы, для которых есть расходы, плюс текущий год.
List<int> expenseYears(List<Expense> expenses, {required int currentYear}) {
  final years = expenses.map((expense) => expense.date.toLocal().year).toSet()
    ..add(currentYear);
  return years.toList()..sort((a, b) => b.compareTo(a));
}
