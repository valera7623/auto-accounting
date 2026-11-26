import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../cars/data/models/car.dart';
import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import '../data/models/app_settings.dart';
import 'data_export.dart';

class BackupFormatException implements Exception {
  BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DecodedBackup {
  const DecodedBackup({required this.snapshot, required this.files});

  final ExportSnapshot snapshot;
  final Map<String, Uint8List> files;
}

class BackupSummary {
  const BackupSummary({
    required this.exportedAt,
    required this.cars,
    required this.maintenance,
    required this.expenses,
    required this.reminders,
    required this.photos,
  });

  final DateTime? exportedAt;
  final int cars;
  final int maintenance;
  final int expenses;
  final int reminders;
  final int photos;
}

bool isSafePhotoPath(String value) {
  final path = normalizeZipName(value);
  if (path.contains('..')) return false;
  final parts = path.split('/');
  if (parts.length != 2 || parts.first != 'photos') return false;
  final name = parts[1];
  if (name.isEmpty || name == '.' || name == '..') return false;
  return !name.contains(':');
}

String normalizeZipName(String name) {
  var value = name.replaceAll('\\', '/').trim();
  while (value.startsWith('./')) {
    value = value.substring(2);
  }
  while (value.startsWith('/')) {
    value = value.substring(1);
  }
  return value;
}

Set<String> photoPathsOf(ExportSnapshot snapshot) {
  final paths = <String>{};
  void add(String? path) {
    if (path == null || !isSafePhotoPath(path)) return;
    paths.add(normalizeZipName(path));
  }

  for (final car in snapshot.cars) {
    add(car.photoPath);
  }
  for (final record in snapshot.maintenance) {
    add(record.receiptPhotoPath);
  }
  for (final expense in snapshot.expenses) {
    add(expense.receiptPhotoPath);
  }
  return paths;
}

Uint8List encodeBackup(String json, Map<String, Uint8List> files) {
  final archive = Archive();
  archive.addFile(ArchiveFile.string('data.json', json));
  for (final entry in files.entries) {
    final name = normalizeZipName(entry.key);
    if (!isSafePhotoPath(name)) continue;
    archive.addFile(ArchiveFile.bytes(name, entry.value));
  }
  return ZipEncoder().encodeBytes(archive);
}

DecodedBackup decodeBackup(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw BackupFormatException('Файл пуст');
  }
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: false);
  } catch (_) {
    throw BackupFormatException('Архив повреждён или это не резервная копия');
  }

  String? json;
  final files = <String, Uint8List>{};
  for (final file in archive.files) {
    if (!file.isFile) continue;
    final name = normalizeZipName(file.name);
    Uint8List? content;
    try {
      content = file.readBytes();
    } catch (_) {
      content = null;
    }
    if (name == 'data.json') {
      if (content == null) {
        throw BackupFormatException('Файл данных в архиве пуст');
      }
      try {
        json = utf8.decode(content);
      } on FormatException {
        throw BackupFormatException('Файл данных в архиве повреждён');
      }
    } else if (isSafePhotoPath(name) && content != null) {
      files[name] = content;
    }
  }
  if (json == null || json.trim().isEmpty) {
    throw BackupFormatException('В архиве нет файла данных');
  }
  final snapshot = parseExportJson(json);
  return DecodedBackup(snapshot: snapshot, files: files);
}

BackupSummary summarizeBackup(DecodedBackup backup) {
  return BackupSummary(
    exportedAt: backup.snapshot.exportedAt,
    cars: backup.snapshot.cars.length,
    maintenance: backup.snapshot.maintenance.length,
    expenses: backup.snapshot.expenses.length,
    reminders: backup.snapshot.reminders.length,
    photos: backup.files.length,
  );
}

ExportSnapshot parseExportJson(String source) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException {
    throw BackupFormatException('Файл данных в архиве повреждён');
  }
  final data = _asMap(decoded, 'Это не резервная копия Авто-учёт');
  if (data['cars'] is! List) {
    throw BackupFormatException('Это не резервная копия Авто-учёт');
  }

  return ExportSnapshot(
    exportedAt: _date(data['exportedAt']) ?? DateTime.now().toUtc(),
    cars: [
      for (final item in data['cars'] as List)
        _car(_asMap(item, 'В архиве повреждена карточка автомобиля')),
    ],
    maintenance: [
      for (final item in _list(data['maintenance']))
        _maintenance(_asMap(item, 'В архиве повреждена запись обслуживания')),
    ],
    expenses: [
      for (final item in _list(data['expenses']))
        _expense(_asMap(item, 'В архиве повреждена запись расхода')),
    ],
    reminders: [
      for (final item in _list(data['reminders']))
        _reminder(_asMap(item, 'В архиве повреждено напоминание')),
    ],
    settings: _settings(data['settings']),
  );
}

Map<String, dynamic> _asMap(Object? value, String message) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry('$key', item));
  }
  throw BackupFormatException(message);
}

List<dynamic> _list(Object? value) {
  if (value == null) return const [];
  if (value is List) return value;
  throw BackupFormatException('Это не резервная копия Авто-учёт');
}

Car _car(Map<String, dynamic> json) {
  final car = Car()
    ..id = _id(json['id'], 'У автомобиля нет номера записи')
    ..brand = _text(json['brand'], 'У автомобиля не указана марка')
    ..model = _text(json['model'], 'У автомобиля не указана модель')
    ..year = _int(json['year'], 'У автомобиля не указан год')
    ..licensePlate = _optionalText(json['licensePlate'])
    ..mileageKm = _optionalInt(json['mileageKm']) ?? 0
    ..photoPath = _optionalPhoto(json['photoPath'])
    ..createdAt = _date(json['createdAt']) ?? DateTime.now().toUtc()
    ..updatedAt = _date(json['updatedAt']) ?? DateTime.now().toUtc();
  return car;
}

MaintenanceRecord _maintenance(Map<String, dynamic> json) {
  final type = _enumByName(
    MaintenanceType.values,
    json['type'],
    'Неизвестный вид обслуживания',
  );
  final custom = _optionalText(json['customTitle']) ??
      (type == MaintenanceType.other ? _optionalText(json['title']) : null);
  return MaintenanceRecord()
    ..id = _id(json['id'], 'У записи обслуживания нет номера')
    ..carId = _id(json['carId'], 'Запись обслуживания не привязана к автомобилю')
    ..type = type
    ..customTitle = custom
    ..date = _requiredDay(json['date'], 'У записи обслуживания нет даты')
    ..mileageKm = _int(json['mileageKm'], 'У записи обслуживания нет пробега')
    ..costMinor = _optionalInt(json['costMinor']) ?? 0
    ..comment = _optionalText(json['comment'])
    ..receiptPhotoPath = _optionalPhoto(json['receiptPhotoPath'])
    ..createdAt = _date(json['createdAt']) ?? DateTime.now().toUtc();
}

Expense _expense(Map<String, dynamic> json) {
  return Expense()
    ..id = _id(json['id'], 'У расхода нет номера записи')
    ..carId = _id(json['carId'], 'Расход не привязан к автомобилю')
    ..category = _enumByName(
      ExpenseCategory.values,
      json['category'],
      'Неизвестная категория расхода',
    )
    ..date = _requiredDay(json['date'], 'У расхода нет даты')
    ..amountMinor = _int(json['amountMinor'], 'У расхода нет суммы')
    ..mileageKm = _optionalInt(json['mileageKm'])
    ..liters = _optionalDouble(json['liters'])
    ..comment = _optionalText(json['comment'])
    ..receiptPhotoPath = _optionalPhoto(json['receiptPhotoPath'])
    ..createdAt = _date(json['createdAt']) ?? DateTime.now().toUtc();
}

Reminder _reminder(Map<String, dynamic> json) {
  final reminder = Reminder()
    ..id = _id(json['id'], 'У напоминания нет номера записи')
    ..carId = _id(json['carId'], 'Напоминание не привязано к автомобилю')
    ..title = _text(json['title'], 'У напоминания нет названия')
    ..kind = _enumByName(
      ReminderKind.values,
      json['kind'],
      'Неизвестный тип напоминания',
    )
    ..source = _enumByName(
      ReminderSource.values,
      json['source'],
      'Неизвестный источник напоминания',
    )
    ..dueMileageKm = _optionalInt(json['dueMileageKm'])
    ..dueDate = _optionalDay(json['dueDate'])
    ..maintenanceRecordId = _optionalInt(json['maintenanceRecordId'])
    ..isCompleted = json['isCompleted'] == true
    ..notified = json['notified'] == true
    ..notificationId = _optionalInt(json['notificationId'])
    ..createdAt = _date(json['createdAt']) ?? DateTime.now().toUtc();
  reminder.notificationId ??= reminder.id;
  return reminder;
}

AppSettings _settings(Object? value) {
  if (value == null) return AppSettings();
  final json = _asMap(value, 'В архиве повреждены настройки');
  return AppSettings()
    ..theme = _enumOr(
      ThemePreference.values,
      json['theme'],
      ThemePreference.system,
    )
    ..distanceUnit = _enumOr(
      DistanceUnit.values,
      json['distanceUnit'],
      DistanceUnit.km,
    )
    ..selectedCarId = _optionalInt(json['selectedCarId']);
}

T _enumByName<T extends Enum>(List<T> values, Object? raw, String message) {
  if (raw is! String) throw BackupFormatException(message);
  for (final value in values) {
    if (value.name == raw) return value;
  }
  throw BackupFormatException(message);
}

T _enumOr<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is! String) return fallback;
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

int _id(Object? value, String message) {
  final parsed = _optionalInt(value);
  if (parsed == null || parsed <= 0) throw BackupFormatException(message);
  return parsed;
}

int _int(Object? value, String message) {
  final parsed = _optionalInt(value);
  if (parsed == null) throw BackupFormatException(message);
  return parsed;
}

int? _optionalInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _optionalDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim().replaceAll(',', '.'));
  return null;
}

String _text(Object? value, String message) {
  final text = _optionalText(value);
  if (text == null) throw BackupFormatException(message);
  return text;
}

String? _optionalText(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  return text;
}

String? _optionalPhoto(Object? value) {
  final text = _optionalText(value);
  if (text == null) return null;
  final path = normalizeZipName(text);
  if (!isSafePhotoPath(path)) {
    throw BackupFormatException('В архиве указан небезопасный путь к фото');
  }
  return path;
}

DateTime _requiredDay(Object? value, String message) {
  final date = _optionalDay(value);
  if (date == null) throw BackupFormatException(message);
  return date;
}

DateTime? _optionalDay(Object? value) {
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) return null;
  return _date(value);
}

DateTime? _date(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(value.trim());
  if (parsed != null) return parsed.toUtc();
  final parts = value.trim().split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime.utc(year, month, day);
}
