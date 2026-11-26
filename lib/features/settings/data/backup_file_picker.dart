import 'package:flutter/services.dart';

class BackupFilePicker {
  const BackupFilePicker();

  static const _channel = MethodChannel(
    'ru.autouchet.auto_accounting/backup',
  );

  Future<Uint8List?> pickZip() async {
    final result = await _channel.invokeMethod<Object?>('pickZip');
    if (result == null) return null;
    if (result is Uint8List) return result;
    if (result is List<int>) return Uint8List.fromList(result);
    return null;
  }
}
