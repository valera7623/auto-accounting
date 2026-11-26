import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/features/settings/data/models/app_settings.dart';
import 'package:auto_accounting/features/settings/domain/data_export.dart';
import 'package:auto_accounting/shared/format/app_format.dart';
import 'package:auto_accounting/shared/format/distance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('мили пересчитываются из километров и обратно', () {
    expect(
      formatMileage(1609, unit: DistanceUnit.mi).replaceAll(RegExp(r'\s'), ' '),
      '1 000 миль',
    );
    expect(
      formatFuelConsumption(5, unit: DistanceUnit.mi),
      contains('миль/галлон'),
    );
    final parsed = parseDistanceField('10', DistanceUnit.mi);
    expect(parsed.invalid, isFalse);
    expect(parsed.kilometers, 16);
    expect(parseDistanceField('', DistanceUnit.km).kilometers, isNull);
    expect(parseDistanceField('abc', DistanceUnit.km).invalid, isTrue);
  });

  test('json и csv содержат автомобиль и расход', () {
    final snapshot = ExportSnapshot(
      exportedAt: DateTime.utc(2026, 11, 23, 12),
      cars: [
        Car()
          ..id = 1
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..licensePlate = 'А123ВС 77'
          ..mileageKm = 11000
          ..createdAt = DateTime.utc(2026, 1, 1)
          ..updatedAt = DateTime.utc(2026, 11, 1),
      ],
      maintenance: const [],
      expenses: [
        Expense()
          ..id = 2
          ..carId = 1
          ..category = ExpenseCategory.fuel
          ..date = DateTime(2026, 11, 1)
          ..amountMinor = 250000
          ..liters = 50
          ..comment = 'АИ-95; чек',
      ],
      reminders: const [],
      settings: AppSettings(),
    );

    final json = exportJson(snapshot);
    expect(json, contains('"brand": "Kia"'));
    expect(json, contains('"amountMinor": 250000'));
    expect(json, contains('"distance": "km"'));

    final csv = exportCsv(snapshot);
    expect(csv, startsWith('\uFEFF'));
    expect(csv, contains('Тип;Номер;Автомобиль;Марка'));
    expect(csv, contains('Kia;Rio;2020'));
    expect(csv, contains('"АИ-95; чек"'));
    expect(csv, contains('2500'));
  });
}
