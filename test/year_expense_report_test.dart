import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/features/statistics/domain/year_expense_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('год раскладывается по месяцам и категориям', () {
    final expenses = [
      Expense()
        ..category = ExpenseCategory.fuel
        ..date = DateTime(2026, 10, 1)
        ..amountMinor = 200000
        ..mileageKm = 10000
        ..liters = 40,
      Expense()
        ..category = ExpenseCategory.fuel
        ..date = DateTime(2026, 11, 1)
        ..amountMinor = 250000
        ..mileageKm = 11000
        ..liters = 50,
      Expense()
        ..category = ExpenseCategory.wash
        ..date = DateTime(2026, 11, 2)
        ..amountMinor = 50000,
      Expense()
        ..category = ExpenseCategory.parking
        ..date = DateTime(2025, 12, 1)
        ..amountMinor = 99900,
    ];
    final report = buildYearExpenseReport(year: 2026, expenses: expenses);

    expect(report.months, hasLength(12));
    expect(report.months[9].amountMinor, 200000);
    expect(report.months[10].amountMinor, 300000);
    expect(report.totalMinor, 500000);
    expect(report.categories.first.category, ExpenseCategory.fuel);
    expect(report.categories.first.amountMinor, 450000);
    expect(
      report.categories.first.shareOf(report.totalMinor),
      closeTo(0.9, 0.001),
    );
    expect(report.categories[1].category, ExpenseCategory.wash);
    expect(report.averageFuelLPer100Km, 5);
    expect(expenseYears(expenses, currentYear: 2026), [2026, 2025]);
  });

  test('пустой год не содержит категорий', () {
    final report = buildYearExpenseReport(expenses: const [], year: 2026);
    expect(report.isEmpty, isTrue);
    expect(report.categories, isEmpty);
    expect(report.months.every((month) => month.amountMinor == 0), isTrue);
  });
}
