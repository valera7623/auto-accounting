import '../data/models/reminder.dart';

/// Чем меньше число, тем раньше нужно показать напоминание.
int reminderUrgency(
  Reminder reminder, {
  required int mileageKm,
  required DateTime now,
}) {
  if (reminder.isCompleted) return 1 << 62;

  switch (reminder.kind) {
    case ReminderKind.mileage:
      final due = reminder.dueMileageKm;
      if (due == null) return 1 << 62;
      return due - mileageKm;
    case ReminderKind.date:
      final due = reminder.dueDate;
      if (due == null) return 1 << 62;
      return due.toLocal().difference(now).inMinutes;
  }
}

Reminder? mostUrgentReminder(
  List<Reminder> reminders, {
  required int mileageKm,
  required DateTime now,
}) {
  Reminder? selected;
  var selectedScore = 1 << 62;

  for (final reminder in reminders) {
    if (reminder.isCompleted) continue;
    final score = reminderUrgency(reminder, mileageKm: mileageKm, now: now);
    if (selected == null || score < selectedScore) {
      selected = reminder;
      selectedScore = score;
    }
  }

  return selected;
}
