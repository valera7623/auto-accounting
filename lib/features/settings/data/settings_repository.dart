import 'package:isar_community/isar.dart';

import 'models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._isar);

  final Isar _isar;

  Stream<AppSettings> watch() {
    return _isar.appSettings
        .watchObjectLazy(0, fireImmediately: true)
        .map((_) => read());
  }

  AppSettings read() => _isar.appSettings.getSync(0) ?? AppSettings();

  Future<AppSettings> current() async => read();

  Future<void> selectCar(int? carId) {
    return _isar.writeTxn(() async {
      final settings = await _isar.appSettings.get(0) ?? AppSettings();
      settings.selectedCarId = carId;
      await _isar.appSettings.put(settings);
    });
  }

  void saveTheme(ThemePreference theme) {
    _update((settings) => settings.theme = theme);
  }

  void saveDistanceUnit(DistanceUnit unit) {
    _update((settings) => settings.distanceUnit = unit);
  }

  void _update(void Function(AppSettings settings) change) {
    _isar.writeTxnSync(() {
      final settings = _isar.appSettings.getSync(0) ?? AppSettings();
      change(settings);
      _isar.appSettings.putSync(settings);
    });
  }
}
