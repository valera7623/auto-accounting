import 'package:material_ui/material_ui.dart';

const carDeleteWarning =
    'Будут удалены этот автомобиль, все записи обслуживания, все расходы, все напоминания и связанные фотографии. Отменить удаление нельзя.';

Future<bool> confirmDeleteCar(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Удалить автомобиль?'),
      content: const Text(carDeleteWarning),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
