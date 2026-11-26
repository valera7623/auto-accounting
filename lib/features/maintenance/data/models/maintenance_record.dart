import 'package:isar_community/isar.dart';

part 'maintenance_record.g.dart';

/// Вид работы. Названия на русском, потому что интерфейс приложения только русский.
enum MaintenanceType {
  oil,
  oilFilter,
  airFilter,
  cabinFilter,
  fuelFilter,
  brakePads,
  brakeDiscs,
  tires,
  battery,
  sparkPlugs,
  coolant,
  transmission,
  service,
  other;

  String get label => switch (this) {
    oil => 'Замена масла',
    oilFilter => 'Масляный фильтр',
    airFilter => 'Воздушный фильтр',
    cabinFilter => 'Салонный фильтр',
    fuelFilter => 'Топливный фильтр',
    brakePads => 'Тормозные колодки',
    brakeDiscs => 'Тормозные диски',
    tires => 'Шины',
    battery => 'Аккумулятор',
    sparkPlugs => 'Свечи зажигания',
    coolant => 'Охлаждающая жидкость',
    transmission => 'Трансмиссия',
    service => 'Техническое обслуживание',
    other => 'Другое',
  };

  int get suggestedIntervalKm => switch (this) {
    oil || oilFilter || airFilter || cabinFilter || fuelFilter => 10000,
    brakePads || brakeDiscs || sparkPlugs => 30000,
    tires => 40000,
    battery => 50000,
    coolant || transmission => 60000,
    service => 15000,
    other => 10000,
  };
}

/// Одна выполненная работа: ТО или замена.
@collection
class MaintenanceRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late int carId;

  @enumerated
  late MaintenanceType type;

  /// Своё название, если выбран тип [MaintenanceType.other].
  String? customTitle;

  @Index()
  late DateTime date;

  late int mileageKm;

  /// Стоимость в копейках.
  int costMinor = 0;

  String? comment;

  String? receiptPhotoPath;

  DateTime createdAt = DateTime.now();

  String get title {
    final custom = customTitle?.trim();
    if (type == MaintenanceType.other && custom != null && custom.isNotEmpty) {
      return custom;
    }
    return type.label;
  }
}
