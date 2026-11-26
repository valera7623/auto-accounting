import '../../expenses/data/models/expense.dart';

/// Средний расход, л/100 км, по полным заправкам.
///
/// Первая заправка задаёт начальный пробег и не входит в израсходованные литры:
/// считаем топливо, залитое после неё, на пройденное расстояние.
double? averageFuelConsumption(List<Expense> expenses) {
  final fillUps =
      expenses
          .where(
            (expense) =>
                expense.category == ExpenseCategory.fuel &&
                expense.liters != null &&
                expense.liters! > 0 &&
                expense.mileageKm != null,
          )
          .toList()
        ..sort((a, b) => a.mileageKm!.compareTo(b.mileageKm!));

  if (fillUps.length < 2) return null;

  final distance = fillUps.last.mileageKm! - fillUps.first.mileageKm!;
  if (distance <= 0) return null;

  final liters = fillUps
      .skip(1)
      .fold<double>(0, (sum, expense) => sum + expense.liters!);
  if (liters <= 0) return null;

  return liters / distance * 100;
}
