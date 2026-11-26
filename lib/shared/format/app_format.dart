import 'package:intl/intl.dart';

import '../../features/settings/data/models/app_settings.dart';
import 'distance.dart';

String formatMileage(int kilometers, {DistanceUnit unit = DistanceUnit.km}) {
  final number = switch (unit) {
    DistanceUnit.km => NumberFormat.decimalPattern('ru').format(kilometers),
    DistanceUnit.mi => NumberFormat.decimalPattern(
      'ru',
    ).format((kilometers / kilometersPerMile).round()),
  };
  return '$number ${distanceSuffix(unit)}';
}

String formatMoney(int minorUnits) {
  final hasKopecks = minorUnits.abs() % 100 != 0;
  return NumberFormat.currency(
    locale: 'ru',
    symbol: '₽',
    decimalDigits: hasKopecks ? 2 : 0,
  ).format(minorUnits / 100);
}

String formatLiters(double liters) {
  final formatted = NumberFormat('#0.#', 'ru').format(liters);
  return '$formatted л';
}

String formatFuelConsumption(
  double? litersPer100Km, {
  DistanceUnit unit = DistanceUnit.km,
}) {
  if (litersPer100Km == null || litersPer100Km <= 0) return '—';
  if (unit == DistanceUnit.km) {
    final formatted = NumberFormat('#0.0', 'ru').format(litersPer100Km);
    return '$formatted л/100 км';
  }
  final milesPerGallon = 235.214583 / litersPer100Km;
  final formatted = NumberFormat('#0.0', 'ru').format(milesPerGallon);
  return '$formatted миль/галлон';
}

String formatDayMonthYear(DateTime date) {
  return DateFormat('d MMMM y', 'ru').format(date.toLocal());
}

String formatMonthName(DateTime date) {
  return DateFormat.MMMM('ru').format(date.toLocal());
}
