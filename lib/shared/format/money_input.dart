/// Переводит ввод вроде «1 250,50» в копейки. Пустая строка — 0.
int? parseMoneyToMinor(String raw) {
  final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (normalized.isEmpty) return 0;
  final value = double.tryParse(normalized);
  if (value == null || value < 0 || value.isNaN || value.isInfinite) {
    return null;
  }
  return (value * 100).round();
}

String formatMoneyInput(int minorUnits) {
  if (minorUnits == 0) return '';
  final rubles = minorUnits / 100;
  if (minorUnits.abs() % 100 == 0) return rubles.toStringAsFixed(0);
  return rubles.toStringAsFixed(2).replaceAll('.', ',');
}
