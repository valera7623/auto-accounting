import '../../../shared/format/app_format.dart';
import '../../settings/data/models/app_settings.dart';
import '../data/models/reminder.dart';

String reminderCountdown(
  Reminder reminder, {
  required int mileageKm,
  required DateTime now,
  DistanceUnit unit = DistanceUnit.km,
}) {
  switch (reminder.kind) {
    case ReminderKind.mileage:
      final due = reminder.dueMileageKm;
      if (due == null) return 'Пробег не указан';
      final left = due - mileageKm;
      if (left > 0) return 'через ${formatMileage(left, unit: unit)}';
      if (left == 0) return 'пора выполнить';
      return 'просрочено на ${formatMileage(-left, unit: unit)}';
    case ReminderKind.date:
      final due = reminder.dueDate;
      if (due == null) return 'Дата не указана';
      final local = due.toLocal();
      final today = DateTime(now.year, now.month, now.day);
      final dueDay = DateTime(local.year, local.month, local.day);
      final days = dueDay.difference(today).inDays;
      if (days > 0) return 'через ${_dayCount(days)}';
      if (days == 0) return 'сегодня';
      return 'просрочено на ${_dayCount(-days)}';
  }
}

String _dayCount(int days) {
  final count = days.abs();
  final mod100 = count % 100;
  final mod10 = count % 10;
  final word = mod100 >= 11 && mod100 <= 14
      ? 'дней'
      : switch (mod10) {
          1 => 'день',
          2 || 3 || 4 => 'дня',
          _ => 'дней',
        };
  return '$count $word';
}
