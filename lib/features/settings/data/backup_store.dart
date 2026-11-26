import 'dart:io';
import 'dart:typed_data';

import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../cars/data/models/car.dart';
import '../../expenses/data/models/expense.dart';
import '../../maintenance/data/models/maintenance_record.dart';
import '../../reminders/data/models/reminder.dart';
import 'models/app_settings.dart';
import 'database_export.dart';
import '../domain/backup_format.dart';
import '../domain/backup_plan.dart';
import '../domain/data_export.dart';

class BackupStore {
  BackupStore(this._isar, {this.documentsDirectory});

  final Isar _isar;
  final Directory? documentsDirectory;

  Future<Uint8List> buildZip() async {
    final snapshot = DatabaseExport(_isar).snapshot();
    final root = await _documents();
    final files = <String, Uint8List>{};
    for (final relative in photoPathsOf(snapshot)) {
      final file = File(path.join(root.path, relative));
      if (!await file.exists()) continue;
      files[relative] = await file.readAsBytes();
    }
    return encodeBackup(exportJson(snapshot), files);
  }

  DecodedBackup inspect(Uint8List bytes) => decodeBackup(bytes);

  Future<ImportResult> restore(Uint8List bytes, ImportMode mode) async {
    final decoded = decodeBackup(bytes);
    final current = DatabaseExport(_isar).snapshot();
    final plan = planImport(
      current: current,
      incoming: decoded.snapshot,
      mode: mode,
    );
    _isar.writeTxnSync(() {
      if (plan.replaceExisting) {
        _isar.reminders.clearSync();
        _isar.expenses.clearSync();
        _isar.maintenanceRecords.clearSync();
        _isar.cars.clearSync();
      }
      if (plan.cars.isNotEmpty) _isar.cars.putAllSync(plan.cars);
      if (plan.maintenance.isNotEmpty) {
        _isar.maintenanceRecords.putAllSync(plan.maintenance);
      }
      if (plan.expenses.isNotEmpty) _isar.expenses.putAllSync(plan.expenses);
      if (plan.reminders.isNotEmpty) {
        _isar.reminders.putAllSync(plan.reminders);
      }
      final settings = plan.settings;
      if (settings != null) _isar.appSettings.putSync(settings);
    });

    var photosIncomplete = false;
    try {
      await _writePhotos(
        decoded.files,
        plan.photoPaths,
        replaceExisting: plan.replaceExisting,
      );
    } catch (_) {
      photosIncomplete = true;
    }
    final result = plan.result;
    return photosIncomplete ? result.withPhotoWarning() : result;
  }

  Future<void> _writePhotos(
    Map<String, Uint8List> files,
    Set<String> paths, {
    required bool replaceExisting,
  }) async {
    final root = await _documents();
    final folder = Directory(path.join(root.path, 'photos'));
    if (replaceExisting && await folder.exists()) {
      await for (final entity in folder.list()) {
        if (entity is File) await entity.delete();
      }
    }
    for (final relative in paths) {
      final bytes = files[relative];
      if (bytes == null || !isSafePhotoPath(relative)) continue;
      final destination = File(path.join(root.path, relative));
      if (!replaceExisting && await destination.exists()) continue;
      await destination.parent.create(recursive: true);
      await destination.writeAsBytes(bytes, flush: true);
    }
  }

  Map<int, int> mileageByCar() {
    return {
      for (final car in _isar.cars.where().anyId().findAllSync())
        car.id: car.mileageKm,
    };
  }

  List<Reminder> incompleteReminders() {
    return [
      for (final reminder in _isar.reminders.where().anyId().findAllSync())
        if (!reminder.isCompleted) reminder,
    ];
  }

  Future<Directory> _documents() async {
    final override = documentsDirectory;
    if (override != null) return override;
    return getApplicationDocumentsDirectory();
  }
}
