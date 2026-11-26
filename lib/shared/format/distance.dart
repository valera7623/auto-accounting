import '../../features/settings/data/models/app_settings.dart';

const kilometersPerMile = 1.609344;

String distanceSuffix(DistanceUnit unit) => switch (unit) {
  DistanceUnit.km => 'км',
  DistanceUnit.mi => 'миль',
};

/// Текст для поля ввода: километры или мили, без единицы измерения.
String distanceFieldText(int kilometers, DistanceUnit unit) {
  if (unit == DistanceUnit.km) return '$kilometers';
  final miles = kilometers / kilometersPerMile;
  final digits = miles >= 20 ? 0 : 1;
  return miles.toStringAsFixed(digits).replaceAll('.', ',');
}

/// Пустая строка даёт `null` и `invalid: false`. Нечисло — `invalid: true`.
({int? kilometers, bool invalid}) parseDistanceField(
  String raw,
  DistanceUnit unit,
) {
  final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (normalized.isEmpty) return (kilometers: null, invalid: false);
  final value = double.tryParse(normalized);
  if (value == null || value < 0 || value.isNaN || value.isInfinite) {
    return (kilometers: null, invalid: true);
  }
  final kilometers = unit == DistanceUnit.km
      ? value.round()
      : (value * kilometersPerMile).round();
  return (kilometers: kilometers, invalid: false);
}
