import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/app_info.dart';
import '../../../core/providers/core_providers.dart';
import '../data/models/app_settings.dart';
import 'backup_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider).value ?? AppSettings();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text('Тема', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemePreference>(
            segments: const [
              ButtonSegment(
                value: ThemePreference.system,
                label: Text('Система'),
              ),
              ButtonSegment(
                value: ThemePreference.light,
                label: Text('Светлая'),
              ),
              ButtonSegment(value: ThemePreference.dark, label: Text('Тёмная')),
            ],
            selected: {settings.theme},
            onSelectionChanged: (selection) {
              ref.read(settingsRepositoryProvider).saveTheme(selection.first);
            },
          ),
          const SizedBox(height: 24),
          Text('Расстояние', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Пробег и средний расход. Объём заправки остаётся в литрах, данные в базе хранятся в километрах.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<DistanceUnit>(
            segments: const [
              ButtonSegment(value: DistanceUnit.km, label: Text('Километры')),
              ButtonSegment(value: DistanceUnit.mi, label: Text('Мили')),
            ],
            selected: {settings.distanceUnit},
            onSelectionChanged: (selection) {
              ref
                  .read(settingsRepositoryProvider)
                  .saveDistanceUnit(selection.first);
            },
          ),
          const SizedBox(height: 24),
          Text('Экспорт', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Таблица для Excel: разделитель «;», кодировка UTF-8. Фото в эти файлы не входят, только пути. Полная копия с фотографиями — в ZIP ниже.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _export(context, ref, csv: false),
            icon: const Icon(Icons.data_object_outlined),
            label: const Text('Экспорт JSON'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _export(context, ref, csv: true),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Экспорт CSV'),
          ),
          const SizedBox(height: 24),
          const BackupSection(),
          const SizedBox(height: 24),
          Text('Данные', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push('/settings/policy'),
            icon: const Icon(Icons.privacy_tip_outlined),
            label: const Text('Политика данных'),
          ),
          const SizedBox(height: 24),
          Text('О приложении', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            '$appName хранит данные только на этом устройстве. $appVersionLabel.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: appName,
              applicationVersion: appVersionLabel,
              applicationLegalese:
                  'Сервера нет. Записи остаются на телефоне, пока вы сами не сохраните копию.',
              children: const [
                Text(
                  'Офлайн-учёт обслуживания, расходов и напоминаний по автомобилям.',
                ),
              ],
            ),
            icon: const Icon(Icons.info_outline),
            label: const Text('О приложении'),
          ),
        ],
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref, {
    required bool csv,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final exporter = ref.read(databaseExportProvider);
      final content = csv ? exporter.csv() : exporter.json();
      final stamp = DateFormat('yyyy-MM-dd-HHmm').format(DateTime.now());
      final extension = csv ? 'csv' : 'json';
      final name = 'avto-uchet-$stamp.$extension';
      final directory = await getApplicationDocumentsDirectory();
      final folder = Directory(path.join(directory.path, 'export'));
      await folder.create(recursive: true);
      final file = File(path.join(folder.path, name));
      await file.writeAsString(content, flush: true);
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                file.path,
                mimeType: csv ? 'text/csv' : 'application/json',
                name: name,
              ),
            ],
            fileNameOverrides: [name],
            title: 'Экспорт Авто-учёт',
          ),
        );
      } catch (_) {
        messenger.showSnackBar(
          SnackBar(content: Text('Файл сохранён: ${file.path}')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось экспортировать данные')),
      );
    }
  }
}
