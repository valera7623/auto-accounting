import 'package:isar_community/isar.dart';

part 'app_settings.g.dart';

enum ThemePreference { system, light, dark }

enum DistanceUnit { km, mi }

/// Единственная запись настроек. Идентификатор всегда 0.
@collection
class AppSettings {
  Id id = 0;

  int? selectedCarId;

  @enumerated
  ThemePreference theme = ThemePreference.system;

  @enumerated
  DistanceUnit distanceUnit = DistanceUnit.km;
}
