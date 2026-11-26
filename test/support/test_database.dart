import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:auto_accounting/core/database/app_database.dart';
import 'package:isar_community/isar.dart';

var _serial = 0;

Future<void> ensureIsarCore() async {
  final library = _linuxLibrary();
  if (library != null) {
    await Isar.initializeIsarCore(libraries: {Abi.linuxX64: library.path});
    return;
  }
  await Isar.initializeIsarCore(download: true);
}

File? _linuxLibrary() {
  if (!Platform.isLinux) return null;
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) return null;

  final json = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
  final packages = json['packages'] as List<dynamic>;
  for (final entry in packages) {
    final package = entry as Map<String, dynamic>;
    if (package['name'] != 'isar_community_flutter_libs') continue;
    final root = Directory.fromUri(
      config.absolute.uri.resolve(package['rootUri'] as String),
    );
    final library = File('${root.path}/linux/libisar.so');
    if (library.existsSync()) return library;
  }
  return null;
}

Future<Isar> openTestDatabase() async {
  await ensureIsarCore();
  final directory = await Directory.systemTemp.createTemp('auto_accounting_');
  _serial += 1;
  return openDatabase(
    directory: directory.path,
    name: 'auto_accounting_test_$_serial',
  );
}
