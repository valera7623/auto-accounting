import '../../reminders/data/models/reminder.dart';
import '../data/models/maintenance_record.dart';

/// Напоминание о следующей такой же работе.
class NextServiceReminder {
  const NextServiceReminder.mileage(this.dueMileageKm)
    : dueDate = null,
      kind = ReminderKind.mileage;

  const NextServiceReminder.date(this.dueDate)
    : dueMileageKm = null,
      kind = ReminderKind.date;

  final ReminderKind kind;
  final int? dueMileageKm;
  final DateTime? dueDate;
}

/// Данные формы обслуживания до записи в базу.
class ServiceEntry {
  const ServiceEntry({
    this.recordId,
    required this.carId,
    required this.type,
    this.customTitle,
    required this.date,
    required this.mileageKm,
    required this.costMinor,
    this.comment,
    this.receiptPhotoPath,
    this.reminder,
  });

  final int? recordId;
  final int carId;
  final MaintenanceType type;
  final String? customTitle;
  final DateTime date;
  final int mileageKm;
  final int costMinor;
  final String? comment;
  final String? receiptPhotoPath;
  final NextServiceReminder? reminder;

  String get title {
    final custom = customTitle?.trim();
    if (type == MaintenanceType.other && custom != null && custom.isNotEmpty) {
      return custom;
    }
    return type.label;
  }
}
