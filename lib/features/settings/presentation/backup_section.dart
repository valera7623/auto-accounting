import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/providers/core_providers.dart';
import '../data/backup_file_picker.dart';
import '../domain/backup_format.dart';
import '../domain/backup_plan.dart';

class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Резервная копия', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'ZIP содержит автомобили, обслуживание, расходы, напоминания и фотографии. Перед восстановлением можно посмотреть, что внутри архива.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _exportZip,
          icon: const Icon(Icons.archive_outlined),
          label: const Text('Сохранить полную копию'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _importZip,
          icon: const Icon(Icons.restore),
          label: const Text('Восстановить из копии'),
        ),
      ],
    );
  }

  Future<void> _exportZip() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(backupStoreProvider).buildZip();
      final stamp = DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now());
      final name = 'avto-uchet-backup-$stamp.zip';
      final directory = await getApplicationDocumentsDirectory();
      final folder = Directory(path.join(directory.path, 'export'));
      await folder.create(recursive: true);
      final file = File(path.join(folder.path, name));
      await file.writeAsBytes(bytes, flush: true);
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(file.path, mimeType: 'application/zip', name: name),
            ],
            fileNameOverrides: [name],
            title: 'Резервная копия Авто-учёт',
          ),
        );
      } catch (_) {
        messenger.showSnackBar(
          SnackBar(content: Text('Копия сохранена: ${file.path}')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось создать резервную копию')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importZip() async {
    final messenger = ScaffoldMessenger.of(context);
    Uint8List? bytes;
    try {
      bytes = await const BackupFilePicker().pickZip();
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось открыть архив')),
      );
      return;
    } on MissingPluginException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Выбор архива доступен в приложении на Android'),
        ),
      );
      return;
    }
    if (bytes == null || !mounted) return;

    final DecodedBackup decoded;
    try {
      decoded = ref.read(backupStoreProvider).inspect(bytes);
    } on BackupFormatException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось прочитать архив')),
      );
      return;
    }

    final mode = await _askMode(summarizeBackup(decoded));
    if (mode == null || !mounted) return;
    if (mode == ImportMode.replace) {
      final confirmed = await _confirmReplace();
      if (!confirmed || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      final result = await ref.read(backupStoreProvider).restore(bytes, mode);
      await _rescheduleReminders();
      if (!mounted) return;
      final photoNote = result.photosIncomplete
          ? ' Часть фотографий не удалось записать.'
          : '';
      messenger.showSnackBar(
        SnackBar(content: Text('${_resultText(result, mode)}$photoNote')),
      );
    } on BackupFormatException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось восстановить данные')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ImportMode?> _askMode(BackupSummary summary) {
    final date = summary.exportedAt == null
        ? 'дата не указана'
        : DateFormat('d MMMM y', 'ru').format(summary.exportedAt!.toLocal());
    return showDialog<ImportMode>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Восстановить данные?'),
        content: Text(
          'Архив от $date.\n'
          'Автомобили: ${summary.cars}\n'
          'Обслуживание: ${summary.maintenance}\n'
          'Расходы: ${summary.expenses}\n'
          'Напоминания: ${summary.reminders}\n'
          'Фотографии: ${summary.photos}\n\n'
          'Замена удалит текущие автомобили, работы, расходы, напоминания и фото на этом устройстве. Добавление оставит текущие записи и допишет только новые.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ImportMode.merge),
            child: const Text('Добавить новые'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ImportMode.replace),
            child: const Text('Заменить всё'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmReplace() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Заменить все данные?'),
        content: const Text(
          'Текущие автомобили, обслуживание, расходы, напоминания и фотографии будут удалены и заменены содержимым архива.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Заменить'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _rescheduleReminders() async {
    final store = ref.read(backupStoreProvider);
    final notifications = ref.read(reminderNotificationsProvider);
    final unit = ref.read(distanceUnitProvider);
    await notifications.cancelAll();
    final mileage = store.mileageByCar();
    for (final reminder in store.incompleteReminders()) {
      await notifications.publish(
        reminder,
        currentMileage: mileage[reminder.carId] ?? 0,
        unit: unit,
      );
    }
  }

  String _resultText(ImportResult result, ImportMode mode) {
    final counts =
        'Автомобили: ${result.cars}, обслуживание: ${result.maintenance}, расходы: ${result.expenses}, напоминания: ${result.reminders}.';
    if (mode == ImportMode.replace) return 'Данные заменены. $counts';
    return 'Добавлены новые записи. $counts Уже были: ${result.skipped}.';
  }
}
