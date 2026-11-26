import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:auto_accounting/features/cars/data/models/car.dart';
import 'package:auto_accounting/features/expenses/data/models/expense.dart';
import 'package:auto_accounting/features/reminders/data/models/reminder.dart';
import 'package:auto_accounting/features/reminders/presentation/reminder_text.dart';
import 'package:auto_accounting/features/settings/data/backup_store.dart';
import 'package:auto_accounting/features/settings/data/models/app_settings.dart';
import 'package:auto_accounting/features/settings/domain/backup_format.dart';
import 'package:auto_accounting/features/settings/domain/backup_plan.dart';
import 'package:auto_accounting/features/settings/domain/data_export.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

void main() {
  test('ближайшее напоминание показывает дни', () {
    final reminder = Reminder()
      ..kind = ReminderKind.date
      ..dueDate = DateTime(2026, 12, 5)
      ..title = 'Страховка';
    expect(
      reminderCountdown(
        reminder,
        mileageKm: 0,
        now: DateTime(2026, 12, 2),
      ),
      'через 3 дня',
    );
    expect(
      reminderCountdown(
        reminder,
        mileageKm: 0,
        now: DateTime(2026, 12, 4),
      ),
      'через 1 день',
    );
    expect(
      reminderCountdown(
        reminder,
        mileageKm: 0,
        now: DateTime(2026, 12, 20),
      ),
      'просрочено на 15 дней',
    );
  });

  test('битый архив и чужой json не читаются', () {
    expect(
      () => decodeBackup(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<BackupFormatException>()),
    );
    final archive = Archive()
      ..addFile(ArchiveFile.string('data.json', '{"hello":1}'));
    final bytes = ZipEncoder().encodeBytes(archive);
    expect(
      () => decodeBackup(bytes),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('небезопасный путь к фото отклоняется', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'data.json',
          exportJson(
            ExportSnapshot(
              exportedAt: DateTime.utc(2026, 11, 26),
              cars: [
                Car()
                  ..id = 1
                  ..brand = 'Kia'
                  ..model = 'Rio'
                  ..year = 2020
                  ..photoPath = '../secrets.txt',
              ],
              maintenance: const [],
              expenses: const [],
              reminders: const [],
              settings: AppSettings(),
            ),
          ),
        ),
      );
    expect(
      () => decodeBackup(ZipEncoder().encodeBytes(archive)),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('добавление пропускает совпавшие id и ключевые поля', () {
    final currentCar = Car()
      ..id = 1
      ..brand = 'Kia'
      ..model = 'Rio'
      ..year = 2020
      ..licensePlate = 'А123ВС 77';
    final current = ExportSnapshot(
      exportedAt: DateTime.utc(2026, 11, 1),
      cars: [currentCar],
      maintenance: const [],
      expenses: [
        Expense()
          ..id = 5
          ..carId = 1
          ..category = ExpenseCategory.fuel
          ..date = DateTime(2026, 11, 1)
          ..amountMinor = 10000,
      ],
      reminders: const [],
      settings: AppSettings(),
    );
    final incoming = ExportSnapshot(
      exportedAt: DateTime.utc(2026, 11, 26),
      cars: [
        Car()
          ..id = 1
          ..brand = 'Другая'
          ..model = 'Машина'
          ..year = 2010,
        Car()
          ..id = 8
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..licensePlate = 'а123вс 77',
        Car()
          ..id = 2
          ..brand = 'Lada'
          ..model = 'Vesta'
          ..year = 2022,
      ],
      maintenance: const [],
      expenses: [
        Expense()
          ..id = 5
          ..carId = 1
          ..category = ExpenseCategory.wash
          ..date = DateTime(2026, 11, 2)
          ..amountMinor = 5000,
        Expense()
          ..id = 9
          ..carId = 8
          ..category = ExpenseCategory.parking
          ..date = DateTime(2026, 11, 3)
          ..amountMinor = 3000,
        Expense()
          ..id = 10
          ..carId = 2
          ..category = ExpenseCategory.parts
          ..date = DateTime(2026, 11, 4)
          ..amountMinor = 7000,
      ],
      reminders: const [],
      settings: AppSettings(),
    );

    final plan = planMerge(current: current, incoming: incoming);
    expect(plan.cars.map((car) => car.id), [2]);
    expect(plan.expenses.map((expense) => expense.id), [9, 10]);
    expect(plan.expenses.map((expense) => expense.carId), [1, 2]);
    expect(plan.skipped, 3);
    expect(plan.settings, isNull);
  });

  test('замена и добавление через zip не портят базу при ошибке', () async {
    final isar = await openTestDatabase();
    addTearDown(() => isar.close(deleteFromDisk: true));
    final documents = await Directory.systemTemp.createTemp('backup_docs_');
    addTearDown(() => documents.delete(recursive: true));
    final photo = File('${documents.path}/photos/car.jpg');
    await photo.parent.create(recursive: true);
    await photo.writeAsBytes([1, 2, 3, 9]);

    isar.writeTxnSync(() {
      isar.cars.putSync(
        Car()
          ..id = 1
          ..brand = 'Kia'
          ..model = 'Rio'
          ..year = 2020
          ..mileageKm = 1000
          ..photoPath = 'photos/car.jpg',
      );
    });

    final store = BackupStore(isar, documentsDirectory: documents);
    final zip = await store.buildZip();
    final decoded = decodeBackup(zip);
    expect(decoded.snapshot.cars.single.brand, 'Kia');
    expect(decoded.files['photos/car.jpg'], [1, 2, 3, 9]);

    expect(
      () => store.restore(Uint8List.fromList([9, 9, 9]), ImportMode.replace),
      throwsA(isA<BackupFormatException>()),
    );
    expect(isar.cars.getSync(1)?.brand, 'Kia');

    isar.writeTxnSync(() => isar.cars.clearSync());
    await photo.delete();
    final replaced = await store.restore(zip, ImportMode.replace);
    expect(replaced.cars, 1);
    expect(isar.cars.getSync(1)?.mileageKm, 1000);
    expect(await photo.readAsBytes(), [1, 2, 3, 9]);

    isar.writeTxnSync(() {
      isar.cars.putSync(
        Car()
          ..id = 3
          ..brand = 'Lada'
          ..model = 'Vesta'
          ..year = 2021,
      );
    });
    final added = await store.restore(zip, ImportMode.merge);
    expect(added.cars, 0);
    expect(isar.cars.getSync(3)?.brand, 'Lada');
    expect(isar.cars.countSync(), 2);
  });
}
