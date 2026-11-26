import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/app_format.dart';
import '../../../shared/format/distance.dart';
import '../../../shared/format/money_input.dart';
import '../../../shared/media/photo_storage.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../../reminders/data/models/reminder.dart';
import '../data/models/maintenance_record.dart';
import '../domain/service_entry.dart';

class MaintenanceFormScreen extends ConsumerStatefulWidget {
  const MaintenanceFormScreen({super.key, required this.carId, this.recordId});

  final int carId;
  final int? recordId;

  @override
  ConsumerState<MaintenanceFormScreen> createState() =>
      _MaintenanceFormScreenState();
}

class _MaintenanceFormScreenState extends ConsumerState<MaintenanceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _mileage = TextEditingController();
  final _cost = TextEditingController();
  final _comment = TextEditingController();
  final _interval = TextEditingController();

  MaintenanceType _type = MaintenanceType.oil;
  DateTime _date = DateTime.now();
  DateTime? _dueDate;
  ReminderKind _reminderKind = ReminderKind.mileage;
  var _remind = false;
  String? _persistedPhoto;
  String? _photoPath;
  var _loading = false;
  var _missing = false;
  var _saving = false;
  var _saved = false;

  bool get _editing => widget.recordId != null;

  @override
  void initState() {
    super.initState();
    final recordId = widget.recordId;
    final unit = ref.read(distanceUnitProvider);
    if (recordId == null) {
      final car = ref.read(carRepositoryProvider).readById(widget.carId);
      _mileage.text = distanceFieldText(car?.mileageKm ?? 0, unit);
      _interval.text = distanceFieldText(_type.suggestedIntervalKm, unit);
      _dueDate = DateTime(_date.year + 1, _date.month, _date.day);
      return;
    }

    _loading = true;
    final record = ref.read(maintenanceRepositoryProvider).readById(recordId);
    if (record == null || record.carId != widget.carId) {
      _loading = false;
      _missing = true;
      return;
    }
    final reminder = ref
        .read(reminderRepositoryProvider)
        .readForRecord(recordId);
    _type = record.type;
    _title.text = record.customTitle ?? '';
    _date = record.date;
    _mileage.text = distanceFieldText(record.mileageKm, unit);
    _cost.text = formatMoneyInput(record.costMinor);
    _comment.text = record.comment ?? '';
    _persistedPhoto = record.receiptPhotoPath;
    _photoPath = record.receiptPhotoPath;
    _interval.text = distanceFieldText(record.type.suggestedIntervalKm, unit);
    _dueDate = DateTime(
      record.date.year + 1,
      record.date.month,
      record.date.day,
    );
    if (reminder != null && !reminder.isCompleted) {
      _remind = true;
      _reminderKind = reminder.kind;
      if (reminder.kind == ReminderKind.mileage &&
          reminder.dueMileageKm != null) {
        final interval = reminder.dueMileageKm! - record.mileageKm;
        _interval.text = distanceFieldText(
          interval > 0 ? interval : record.type.suggestedIntervalKm,
          unit,
        );
      }
      if (reminder.dueDate != null) _dueDate = reminder.dueDate;
    }
    _loading = false;
  }

  @override
  void dispose() {
    if (!_saved && _photoPath != null && _photoPath != _persistedPhoto) {
      PhotoStorage().delete(_photoPath);
    }
    _title.dispose();
    _mileage.dispose();
    _cost.dispose();
    _comment.dispose();
    _interval.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Редактирование записи' : 'Новая запись'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _missing
          ? const Center(child: Text('Запись не найдена'))
          : _form(context),
      bottomNavigationBar: _loading || _missing
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Сохранение…' : 'Сохранить'),
                ),
              ),
            ),
    );
  }

  Widget _form(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unit = ref.watch(distanceUnitProvider);
    final mileage = parseDistanceField(_mileage.text, unit);
    final interval = parseDistanceField(_interval.text, unit);
    final dueMileage = mileage.kilometers == null || interval.kilometers == null
        ? null
        : mileage.kilometers! + interval.kilometers!;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          DropdownButtonFormField<MaintenanceType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Тип работ'),
            items: [
              for (final type in MaintenanceType.values)
                DropdownMenuItem(value: type, child: Text(type.label)),
            ],
            onChanged: (type) {
              if (type == null) return;
              setState(() {
                _type = type;
                if (!_editing) {
                  _interval.text = distanceFieldText(
                    type.suggestedIntervalKm,
                    ref.read(distanceUnitProvider),
                  );
                }
              });
            },
          ),
          if (_type == MaintenanceType.other) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Название'),
              validator: (value) {
                if (_type != MaintenanceType.other) return null;
                if (value == null || value.trim().isEmpty) {
                  return 'Укажите название';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Дата'),
            subtitle: Text(formatDayMonthYear(_date)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickWorkDate,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _mileage,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'Пробег',
              suffixText: distanceSuffix(unit),
            ),
            validator: (value) {
              final parsed = parseDistanceField(value ?? '', unit);
              if (parsed.invalid || parsed.kilometers == null) {
                return 'Укажите пробег';
              }
              return null;
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _cost,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Стоимость',
              suffixText: '₽',
              helperText: 'Можно оставить пустым',
            ),
            validator: (value) {
              if (parseMoneyToMinor(value ?? '') == null) {
                return 'Укажите стоимость';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _comment,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Комментарий'),
          ),
          const SizedBox(height: 16),
          Text('Фото чека', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Material(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _pickPhoto,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _photoPath == null
                    ? const Center(
                        child: Icon(Icons.receipt_long_outlined, size: 42),
                      )
                    : StoredPhoto(
                        relativePath: _photoPath,
                        icon: Icons.receipt_long_outlined,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Напомнить о следующей замене'),
            value: _remind,
            onChanged: (value) => setState(() => _remind = value),
          ),
          if (_remind) ...[
            const SizedBox(height: 8),
            SegmentedButton<ReminderKind>(
              segments: const [
                ButtonSegment(
                  value: ReminderKind.mileage,
                  label: Text('По пробегу'),
                  icon: Icon(Icons.speed),
                ),
                ButtonSegment(
                  value: ReminderKind.date,
                  label: Text('По дате'),
                  icon: Icon(Icons.event_outlined),
                ),
              ],
              selected: {_reminderKind},
              onSelectionChanged: (selection) =>
                  setState(() => _reminderKind = selection.first),
            ),
            const SizedBox(height: 12),
            if (_reminderKind == ReminderKind.mileage)
              TextFormField(
                controller: _interval,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Через',
                  suffixText: distanceSuffix(unit),
                  helperText: dueMileage == null
                      ? 'Например, ${distanceFieldText(_type.suggestedIntervalKm, unit)}'
                      : 'Напоминание на ${formatMileage(dueMileage, unit: unit)}',
                ),
                validator: (value) {
                  if (!_remind || _reminderKind != ReminderKind.mileage) {
                    return null;
                  }
                  final parsed = parseDistanceField(value ?? '', unit);
                  if (parsed.invalid ||
                      parsed.kilometers == null ||
                      parsed.kilometers! <= 0) {
                    return 'Укажите интервал больше нуля';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              )
            else
              FormField<DateTime>(
                initialValue: _dueDate,
                validator: (_) {
                  if (!_remind || _reminderKind != ReminderKind.date) {
                    return null;
                  }
                  final due = _dueDate;
                  if (due == null) {
                    return 'Выберите дату напоминания';
                  }
                  final work = DateTime(_date.year, _date.month, _date.day);
                  final target = DateTime(due.year, due.month, due.day);
                  if (target.isBefore(work)) {
                    return 'Дата напоминания раньше даты работы';
                  }
                  return null;
                },
                builder: (field) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Дата напоминания'),
                  subtitle: Text(
                    field.errorText ??
                        (_dueDate == null
                            ? 'Не выбрана'
                            : formatDayMonthYear(_dueDate!)),
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    await _pickDueDate();
                    field.didChange(_dueDate);
                  },
                ),
              ),
          ],
          if (_editing) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _saving ? null : _confirmDelete,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Удалить запись'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickWorkDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _pickDueDate() async {
    final initial = _dueDate ?? _date.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked == null) return;
    setState(() => _dueDate = picked);
  }

  Future<void> _pickPhoto() async {
    final choice = await showModalBottomSheet<_ReceiptPhotoChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Выбрать из галереи'),
              onTap: () => Navigator.pop(context, _ReceiptPhotoChoice.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Сделать фото'),
              onTap: () => Navigator.pop(context, _ReceiptPhotoChoice.camera),
            ),
            if (_photoPath != null)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: const Text('Удалить фото'),
                onTap: () => Navigator.pop(context, _ReceiptPhotoChoice.remove),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == _ReceiptPhotoChoice.remove) {
      await _replacePhoto(null);
      return;
    }
    try {
      final image = await ImagePicker().pickImage(
        source: choice == _ReceiptPhotoChoice.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      final stored = await ref.read(photoStorageProvider).save(image);
      await _replacePhoto(stored);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Не удалось открыть фото')));
    }
  }

  Future<void> _replacePhoto(String? next) async {
    final previous = _photoPath;
    if (previous != null && previous != _persistedPhoto && previous != next) {
      await PhotoStorage().delete(previous);
    }
    if (!mounted) return;
    setState(() => _photoPath = next);
  }

  NextServiceReminder? _reminder() {
    if (!_remind) return null;
    if (_reminderKind == ReminderKind.mileage) {
      final unit = ref.read(distanceUnitProvider);
      final mileage = parseDistanceField(_mileage.text, unit).kilometers!;
      final interval = parseDistanceField(_interval.text, unit).kilometers!;
      return NextServiceReminder.mileage(mileage + interval);
    }
    return NextServiceReminder.date(_dueDate!);
  }

  Future<void> _save() async {
    if (_saving || _formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    final cost = parseMoneyToMinor(_cost.text) ?? 0;
    final entry = ServiceEntry(
      recordId: widget.recordId,
      carId: widget.carId,
      type: _type,
      customTitle: _title.text,
      date: _date,
      mileageKm: parseDistanceField(
        _mileage.text,
        ref.read(distanceUnitProvider),
      ).kilometers!,
      costMinor: cost,
      comment: _comment.text,
      receiptPhotoPath: _photoPath,
      reminder: _reminder(),
    );
    try {
      await ref.read(maintenanceLogProvider).save(entry);
      if (_persistedPhoto != null && _persistedPhoto != _photoPath) {
        await PhotoStorage().delete(_persistedPhoto);
      }
      _saved = true;
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить запись')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final id = widget.recordId;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить запись?'),
        content: const Text(
          'Работа и связанное напоминание будут удалены с устройства.',
        ),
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
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final photo = await ref.read(maintenanceLogProvider).deleteRecord(id);
      await PhotoStorage().delete(photo);
      _saved = true;
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить запись')),
      );
    }
  }
}

enum _ReceiptPhotoChoice { gallery, camera, remove }
