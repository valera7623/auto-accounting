import 'package:isar_community/isar.dart';

part 'car.g.dart';

/// Автомобиль, который пользователь ведёт в учёте.
@collection
class Car {
  Id id = Isar.autoIncrement;

  late String brand;

  late String model;

  late int year;

  String? licensePlate;

  int mileageKm = 0;

  /// Путь к фото относительно каталога документов приложения.
  String? photoPath;

  DateTime createdAt = DateTime.now();

  @Index()
  DateTime updatedAt = DateTime.now();

  String get title => '$brand $model'.trim();
}

/// Пустая строка становится отсутствием номера, остальные приводятся к одному виду.
String? normalizeLicensePlate(String raw) {
  final normalized = raw.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
  if (normalized.isEmpty) return null;
  return normalized;
}
