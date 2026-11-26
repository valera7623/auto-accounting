import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/format/distance.dart';
import '../../../shared/media/photo_storage.dart';
import '../../../shared/widgets/stored_photo.dart';
import '../data/models/car.dart';
import 'car_delete_dialog.dart';

class CarFormScreen extends ConsumerStatefulWidget {
  const CarFormScreen({super.key, this.carId});

  final int? carId;

  @override
  ConsumerState<CarFormScreen> createState() => _CarFormScreenState();
}

class _CarFormScreenState extends ConsumerState<CarFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _plate = TextEditingController();
  final _mileage = TextEditingController();

  String? _persistedPhoto;
  String? _photoPath;
  DateTime? _createdAt;
  var _loading = false;
  var _missing = false;
  var _saving = false;
  var _saved = false;

  bool get _isEditing => widget.carId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.carId;
    if (id == null) return;
    _loading = true;
    Future<void>(() async {
      final car = await ref.read(carRepositoryProvider).getById(id);
      if (!mounted) return;
      if (car == null) {
        setState(() {
          _loading = false;
          _missing = true;
        });
        return;
      }
      _brand.text = car.brand;
      _model.text = car.model;
      _year.text = '${car.year}';
      _plate.text = car.licensePlate ?? '';
      _mileage.text = distanceFieldText(
        car.mileageKm,
        ref.read(distanceUnitProvider),
      );
      _persistedPhoto = car.photoPath;
      _photoPath = car.photoPath;
      _createdAt = car.createdAt;
      setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    if (!_saved && _photoPath != null && _photoPath != _persistedPhoto) {
      PhotoStorage().delete(_photoPath);
    }
    _brand.dispose();
    _model.dispose();
    _year.dispose();
    _plate.dispose();
    _mileage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditing ? 'Редактирование' : 'Новый автомобиль';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _buildBody(context),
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

  Widget _buildBody(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_missing) {
      return const Center(child: Text('Автомобиль не найден'));
    }

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _PhotoPicker(relativePath: _photoPath, onPick: _pickPhoto),
          const SizedBox(height: 20),
          TextFormField(
            controller: _brand,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Марка',
              counterText: '',
            ),
            validator: (value) => _required(value, 'Укажите марку'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _model,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Модель',
              counterText: '',
            ),
            validator: (value) => _required(value, 'Укажите модель'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _year,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Год выпуска',
              hintText: '2018',
              counterText: '',
            ),
            validator: _validateYear,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _plate,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            maxLength: 16,
            decoration: const InputDecoration(
              labelText: 'Госномер',
              hintText: 'А000АА 00',
              helperText: 'Необязательно',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _mileage,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'Текущий пробег',
              suffixText: distanceSuffix(ref.watch(distanceUnitProvider)),
            ),
            validator: (value) {
              final parsed = parseDistanceField(
                value ?? '',
                ref.read(distanceUnitProvider),
              );
              if (parsed.invalid || parsed.kilometers == null) {
                return 'Укажите пробег';
              }
              return null;
            },
          ),
          if (_isEditing) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _saving ? null : _confirmDelete,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Удалить автомобиль'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Выбрать из галереи'),
                onTap: () => Navigator.pop(context, _PhotoChoice.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Сделать фото'),
                onTap: () => Navigator.pop(context, _PhotoChoice.camera),
              ),
              if (_photoPath != null)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: scheme.error),
                  title: Text(
                    'Удалить фото',
                    style: TextStyle(color: scheme.error),
                  ),
                  onTap: () => Navigator.pop(context, _PhotoChoice.remove),
                ),
            ],
          ),
        );
      },
    );
    if (source == null || !mounted) return;

    if (source == _PhotoChoice.remove) {
      await _replacePhoto(null);
      return;
    }

    try {
      final image = await ImagePicker().pickImage(
        source: source == _PhotoChoice.camera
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
    if (_saving) return;
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);

    final car = Car()
      ..brand = _brand.text.trim()
      ..model = _model.text.trim()
      ..year = int.parse(_year.text)
      ..licensePlate = normalizeLicensePlate(_plate.text)
      ..mileageKm = parseDistanceField(
        _mileage.text,
        ref.read(distanceUnitProvider),
      ).kilometers!
      ..photoPath = _photoPath
      ..updatedAt = DateTime.now();

    if (widget.carId != null) {
      car.id = widget.carId!;
      car.createdAt = _createdAt ?? DateTime.now();
    }

    try {
      final previousPhoto = _persistedPhoto;
      final id = await ref.read(carRepositoryProvider).save(car);
      _persistedPhoto = _photoPath;
      if (previousPhoto != null && previousPhoto != _photoPath) {
        await PhotoStorage().delete(previousPhoto);
      }
      await ref.read(settingsRepositoryProvider).selectCar(id);
      _saved = true;
      if (!mounted) return;
      context.go('/cars/$id');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить автомобиль')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final id = widget.carId;
    if (id == null) return;
    final confirmed = await confirmDeleteCar(context);
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      final records = ref.read(maintenanceRepositoryProvider).readByCar(id);
      final expenses = ref.read(expenseRepositoryProvider).readByCar(id);
      final reminders = ref.read(reminderRepositoryProvider).readByCar(id);
      final photo = await ref.read(carRepositoryProvider).delete(id);
      final storage = ref.read(photoStorageProvider);
      final notifications = ref.read(reminderNotificationsProvider);
      await storage.delete(photo);
      for (final record in records) {
        await storage.delete(record.receiptPhotoPath);
      }
      for (final expense in expenses) {
        await storage.delete(expense.receiptPhotoPath);
      }
      for (final reminder in reminders) {
        final notificationId = reminder.notificationId;
        if (notificationId != null) await notifications.cancel(notificationId);
      }
      _saved = true;
      if (!mounted) return;
      context.go('/cars');
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось удалить автомобиль')),
      );
    }
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.relativePath, required this.onPick});

  final String? relativePath;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Фото', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPick,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StoredPhoto(relativePath: relativePath),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(
                            alpha: 0.92,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_camera_outlined, size: 18),
                              SizedBox(width: 6),
                              Text('Изменить'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _PhotoChoice { gallery, camera, remove }

String? _required(String? value, String message) {
  if (value == null || value.trim().isEmpty) return message;
  return null;
}

String? _validateYear(String? value) {
  final year = int.tryParse(value?.trim() ?? '');
  final maxYear = DateTime.now().year + 1;
  if (year == null) return 'Укажите год выпуска';
  if (year < 1950 || year > maxYear) {
    return 'Год должен быть от 1950 до $maxYear';
  }
  return null;
}
