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
import '../data/models/expense.dart';
import '../domain/expense_entry.dart';

class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, required this.carId, this.expenseId});

  final int carId;
  final int? expenseId;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _mileage = TextEditingController();
  final _liters = TextEditingController();
  final _comment = TextEditingController();

  ExpenseCategory _category = ExpenseCategory.fuel;
  DateTime _date = DateTime.now();
  String? _persistedPhoto;
  String? _photoPath;
  var _loading = false;
  var _missing = false;
  var _saving = false;
  var _saved = false;

  bool get _editing => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    final expenseId = widget.expenseId;
    if (expenseId == null) {
      final car = ref.read(carRepositoryProvider).readById(widget.carId);
      if (car != null) {
        _mileage.text = distanceFieldText(
          car.mileageKm,
          ref.read(distanceUnitProvider),
        );
      }
      return;
    }

    _loading = true;
    final expense = ref.read(expenseRepositoryProvider).readById(expenseId);
    if (expense == null || expense.carId != widget.carId) {
      _loading = false;
      _missing = true;
      return;
    }
    _category = expense.category;
    _date = expense.date;
    _amount.text = formatMoneyInput(expense.amountMinor);
    _mileage.text = expense.mileageKm == null
        ? ''
        : distanceFieldText(expense.mileageKm!, ref.read(distanceUnitProvider));
    _liters.text = expense.liters == null
        ? ''
        : expense.liters!
              .toStringAsFixed(
                expense.liters! == expense.liters!.roundToDouble() ? 0 : 1,
              )
              .replaceAll('.', ',');
    _comment.text = expense.comment ?? '';
    _persistedPhoto = expense.receiptPhotoPath;
    _photoPath = expense.receiptPhotoPath;
    _loading = false;
  }

  @override
  void dispose() {
    if (!_saved && _photoPath != null && _photoPath != _persistedPhoto) {
      PhotoStorage().delete(_photoPath);
    }
    _amount.dispose();
    _mileage.dispose();
    _liters.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Редактирование расхода' : 'Новый расход'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _missing
          ? const Center(child: Text('Расход не найден'))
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
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          DropdownButtonFormField<ExpenseCategory>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Категория'),
            items: [
              for (final category in ExpenseCategory.values)
                DropdownMenuItem(value: category, child: Text(category.label)),
            ],
            onChanged: (category) {
              if (category == null) return;
              setState(() => _category = category);
            },
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Дата'),
            subtitle: Text(formatDayMonthYear(_date)),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Сумма',
              suffixText: '₽',
            ),
            validator: (value) {
              final amount = parseMoneyToMinor(value ?? '');
              if (amount == null || amount <= 0) return 'Укажите сумму';
              return null;
            },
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
              suffixText: distanceSuffix(ref.watch(distanceUnitProvider)),
              helperText: _category == ExpenseCategory.fuel
                  ? 'Нужен вместе с литрами для среднего расхода'
                  : 'Необязательно',
            ),
            validator: (value) {
              final parsed = parseDistanceField(
                value ?? '',
                ref.read(distanceUnitProvider),
              );
              if (parsed.invalid) return 'Укажите пробег';
              return null;
            },
          ),
          if (_category == ExpenseCategory.fuel) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _liters,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Литры',
                suffixText: 'л',
                helperText: 'Необязательно, но нужно для среднего расхода',
              ),
              validator: (value) {
                final raw = value?.trim() ?? '';
                if (raw.isEmpty) return null;
                final liters = double.tryParse(raw.replaceAll(',', '.'));
                if (liters == null || liters <= 0) return 'Укажите литры';
                return null;
              },
            ),
          ],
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
          if (_editing) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _saving ? null : _confirmDelete,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Удалить расход'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _pickPhoto() async {
    final choice = await showModalBottomSheet<_ReceiptChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Выбрать из галереи'),
              onTap: () => Navigator.pop(context, _ReceiptChoice.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Сделать фото'),
              onTap: () => Navigator.pop(context, _ReceiptChoice.camera),
            ),
            if (_photoPath != null)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: const Text('Удалить фото'),
                onTap: () => Navigator.pop(context, _ReceiptChoice.remove),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == _ReceiptChoice.remove) {
      await _replacePhoto(null);
      return;
    }
    try {
      final image = await ImagePicker().pickImage(
        source: choice == _ReceiptChoice.camera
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

  Future<void> _save() async {
    if (_saving || _formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    final mileage = parseDistanceField(
      _mileage.text,
      ref.read(distanceUnitProvider),
    );
    final litersRaw = _liters.text.trim().replaceAll(',', '.');
    final entry = ExpenseEntry(
      id: widget.expenseId,
      carId: widget.carId,
      category: _category,
      date: _date,
      amountMinor: parseMoneyToMinor(_amount.text) ?? 0,
      mileageKm: mileage.kilometers,
      liters: _category == ExpenseCategory.fuel && litersRaw.isNotEmpty
          ? double.parse(litersRaw)
          : null,
      comment: _comment.text,
      receiptPhotoPath: _photoPath,
    );
    try {
      ref.read(expenseLogProvider).save(entry);
      await ref.read(mileageAlertsProvider).publishForCar(widget.carId);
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
        const SnackBar(content: Text('Не удалось сохранить расход')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final id = widget.expenseId;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить расход?'),
        content: const Text('Запись и фото чека будут удалены с устройства.'),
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
      final photo = ref.read(expenseLogProvider).delete(id);
      await PhotoStorage().delete(photo);
      _saved = true;
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить расход')),
      );
    }
  }
}

enum _ReceiptChoice { gallery, camera, remove }
