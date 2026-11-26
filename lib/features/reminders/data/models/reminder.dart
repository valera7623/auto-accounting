import 'package:isar_community/isar.dart';

part 'reminder.g.dart';

enum ReminderKind { mileage, date }

enum ReminderSource { maintenance, insurance, inspection, tires, custom }

/// Напоминание по пробегу или по дате. Уведомление планируется локально.
@collection
class Reminder {
  Id id = Isar.autoIncrement;

  @Index()
  late int carId;

  late String title;

  @enumerated
  late ReminderKind kind;

  @enumerated
  late ReminderSource source;

  int? dueMileageKm;

  @Index()
  DateTime? dueDate;

  int? maintenanceRecordId;

  bool isCompleted = false;

  /// Идентификатор для flutter_local_notifications.
  int? notificationId;

  /// Для напоминания по пробегу: уведомление уже показано.
  bool notified = false;

  DateTime createdAt = DateTime.now();
}
