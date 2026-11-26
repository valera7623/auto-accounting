import '../data/models/expense.dart';

/// Данные формы расхода до записи в базу.
class ExpenseEntry {
  const ExpenseEntry({
    this.id,
    required this.carId,
    required this.category,
    required this.date,
    required this.amountMinor,
    this.mileageKm,
    this.liters,
    this.comment,
    this.receiptPhotoPath,
  });

  final int? id;
  final int carId;
  final ExpenseCategory category;
  final DateTime date;
  final int amountMinor;
  final int? mileageKm;
  final double? liters;
  final String? comment;
  final String? receiptPhotoPath;
}
