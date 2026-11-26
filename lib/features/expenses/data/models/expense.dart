import 'package:isar_community/isar.dart';

part 'expense.g.dart';

enum ExpenseCategory {
  fuel,
  wash,
  parking,
  fine,
  parts,
  other;

  String get label => switch (this) {
    fuel => 'Топливо',
    wash => 'Мойка',
    parking => 'Парковка',
    fine => 'Штрафы',
    parts => 'Запчасти',
    other => 'Прочее',
  };
}

/// Расход по автомобилю. Сумма хранится в копейках.
@collection
class Expense {
  Id id = Isar.autoIncrement;

  @Index()
  late int carId;

  @enumerated
  late ExpenseCategory category;

  @Index()
  late DateTime date;

  late int amountMinor;

  int? mileageKm;

  /// Литры, если это заправка. Нужны для среднего расхода.
  double? liters;

  String? comment;

  String? receiptPhotoPath;

  DateTime createdAt = DateTime.now();
}
