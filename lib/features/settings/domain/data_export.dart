import 'dart:convert';

import '../../cars/data/models/car.dart';
import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import '../data/models/app_settings.dart';

/// Снимок локальной базы. Расстояния в километрах, суммы в копейках.
class ExportSnapshot {
  const ExportSnapshot({
    required this.exportedAt,
    required this.cars,
    required this.maintenance,
    required this.expenses,
    required this.reminders,
    required this.settings,
  });

  final DateTime exportedAt;
  final List<Car> cars;
  final List<MaintenanceRecord> maintenance;
  final List<Expense> expenses;
  final List<Reminder> reminders;
  final AppSettings settings;
}

String exportJson(ExportSnapshot snapshot) {
  final data = {
    'exportedAt': snapshot.exportedAt.toUtc().toIso8601String(),
    'заголовки': _jsonHeaders,
    'units': {'distance': 'km', 'money': 'kopecks', 'volume': 'liters'},
    'settings': {
      'theme': snapshot.settings.theme.name,
      'distanceUnit': snapshot.settings.distanceUnit.name,
      'selectedCarId': snapshot.settings.selectedCarId,
    },
    'cars': [
      for (final car in snapshot.cars)
        {
          'id': car.id,
          'brand': car.brand,
          'model': car.model,
          'year': car.year,
          'licensePlate': car.licensePlate,
          'mileageKm': car.mileageKm,
          'photoPath': car.photoPath,
          'createdAt': car.createdAt.toUtc().toIso8601String(),
          'updatedAt': car.updatedAt.toUtc().toIso8601String(),
        },
    ],
    'maintenance': [
      for (final record in snapshot.maintenance)
        {
          'id': record.id,
          'carId': record.carId,
          'type': record.type.name,
          'title': record.title,
          'customTitle': record.customTitle,
          'date': _day(record.date),
          'mileageKm': record.mileageKm,
          'costMinor': record.costMinor,
          'comment': record.comment,
          'receiptPhotoPath': record.receiptPhotoPath,
          'createdAt': record.createdAt.toUtc().toIso8601String(),
        },
    ],
    'expenses': [
      for (final expense in snapshot.expenses)
        {
          'id': expense.id,
          'carId': expense.carId,
          'category': expense.category.name,
          'date': _day(expense.date),
          'amountMinor': expense.amountMinor,
          'mileageKm': expense.mileageKm,
          'liters': expense.liters,
          'comment': expense.comment,
          'receiptPhotoPath': expense.receiptPhotoPath,
          'createdAt': expense.createdAt.toUtc().toIso8601String(),
        },
    ],
    'reminders': [
      for (final reminder in snapshot.reminders)
        {
          'id': reminder.id,
          'carId': reminder.carId,
          'title': reminder.title,
          'kind': reminder.kind.name,
          'source': reminder.source.name,
          'dueMileageKm': reminder.dueMileageKm,
          'dueDate': reminder.dueDate == null ? null : _day(reminder.dueDate!),
          'maintenanceRecordId': reminder.maintenanceRecordId,
          'isCompleted': reminder.isCompleted,
          'notified': reminder.notified,
          'notificationId': reminder.notificationId,
          'createdAt': reminder.createdAt.toUtc().toIso8601String(),
        },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(data);
}

String exportCsv(ExportSnapshot snapshot) {
  final rows = <List<String>>[
    [
      'Тип',
      'Номер',
      'Автомобиль',
      'Марка',
      'Модель',
      'Год',
      'Госномер',
      'Пробег, км',
      'Категория',
      'Работа',
      'Дата',
      'Сумма, руб',
      'Литры',
      'Комментарий',
      'Название',
      'Пробег напоминания, км',
      'Дата напоминания',
      'Выполнено',
    ],
    for (final car in snapshot.cars)
      [
        'автомобиль',
        '${car.id}',
        '${car.id}',
        car.brand,
        car.model,
        '${car.year}',
        car.licensePlate ?? '',
        '${car.mileageKm}',
        '',
        '',
        '',
        '',
        '',
        '',
        car.title,
        '',
        '',
        '',
      ],
    for (final record in snapshot.maintenance)
      [
        'обслуживание',
        '${record.id}',
        '${record.carId}',
        '',
        '',
        '',
        '',
        '${record.mileageKm}',
        '',
        record.type.label,
        _day(record.date),
        _rubles(record.costMinor),
        '',
        record.comment ?? '',
        record.title,
        '',
        '',
        '',
      ],
    for (final expense in snapshot.expenses)
      [
        'расход',
        '${expense.id}',
        '${expense.carId}',
        '',
        '',
        '',
        '',
        expense.mileageKm?.toString() ?? '',
        expense.category.label,
        '',
        _day(expense.date),
        _rubles(expense.amountMinor),
        expense.liters?.toString() ?? '',
        expense.comment ?? '',
        expense.category.label,
        '',
        '',
        '',
      ],
    for (final reminder in snapshot.reminders)
      [
        'напоминание',
        '${reminder.id}',
        '${reminder.carId}',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        reminder.title,
        reminder.dueMileageKm?.toString() ?? '',
        reminder.dueDate == null ? '' : _day(reminder.dueDate!),
        reminder.isCompleted ? 'да' : 'нет',
      ],
  ];

  final buffer = StringBuffer('\uFEFF');
  for (final row in rows) {
    buffer.writeln(row.map(_csvField).join(';'));
  }
  return buffer.toString();
}

const _jsonHeaders = {
  'exportedAt': 'Дата выгрузки',
  'brand': 'Марка',
  'model': 'Модель',
  'year': 'Год',
  'licensePlate': 'Госномер',
  'mileageKm': 'Пробег, км',
  'photoPath': 'Фото',
  'type': 'Вид обслуживания',
  'customTitle': 'Своё название',
  'date': 'Дата',
  'costMinor': 'Стоимость, копейки',
  'amountMinor': 'Сумма, копейки',
  'category': 'Категория',
  'liters': 'Литры',
  'comment': 'Комментарий',
  'title': 'Название',
  'kind': 'Тип напоминания',
  'dueMileageKm': 'Пробег напоминания, км',
  'dueDate': 'Дата напоминания',
  'isCompleted': 'Выполнено',
};

String _day(DateTime value) {
  final local = value.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _rubles(int minor) {
  final rubles = minor / 100;
  if (minor.abs() % 100 == 0) return rubles.toStringAsFixed(0);
  return rubles.toStringAsFixed(2);
}

String _csvField(String value) {
  if (value.contains(';') || value.contains('"') || value.contains('\n')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
