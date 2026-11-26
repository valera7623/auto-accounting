import 'package:isar_community/isar.dart';

import '../../cars/data/models/car.dart';
import '../domain/expense_entry.dart';
import 'models/expense.dart';

/// Сохраняет расход и при необходимости поднимает пробег автомобиля.
class ExpenseLog {
  ExpenseLog(this._isar);

  final Isar _isar;

  int save(ExpenseEntry entry) {
    late final int id;
    _isar.writeTxnSync(() {
      final existing = entry.id == null
          ? null
          : _isar.expenses.getSync(entry.id!);
      final expense = Expense()
        ..carId = entry.carId
        ..category = entry.category
        ..date = _dateOnly(entry.date)
        ..amountMinor = entry.amountMinor
        ..mileageKm = entry.mileageKm
        ..liters = entry.category == ExpenseCategory.fuel ? entry.liters : null
        ..comment = _blankToNull(entry.comment)
        ..receiptPhotoPath = entry.receiptPhotoPath
        ..createdAt = existing?.createdAt ?? DateTime.now();
      if (entry.id != null) expense.id = entry.id!;
      id = _isar.expenses.putSync(expense);

      final mileage = entry.mileageKm;
      final car = _isar.cars.getSync(entry.carId);
      if (car != null && mileage != null && mileage > car.mileageKm) {
        car.mileageKm = mileage;
        car.updatedAt = DateTime.now();
        _isar.cars.putSync(car);
      }
    });
    return id;
  }

  String? delete(int id) {
    String? photoPath;
    _isar.writeTxnSync(() {
      photoPath = _isar.expenses.getSync(id)?.receiptPhotoPath;
      _isar.expenses.deleteSync(id);
    });
    return photoPath;
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}

DateTime _dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
