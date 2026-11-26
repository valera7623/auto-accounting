import 'package:isar_community/isar.dart';

import 'models/expense.dart';

class ExpenseRepository {
  ExpenseRepository(this._isar);

  final Isar _isar;

  Stream<List<Expense>> watchByCar(int carId) {
    return _isar.expenses
        .filter()
        .carIdEqualTo(carId)
        .watchLazy(fireImmediately: true)
        .map((_) => readByCar(carId));
  }

  List<Expense> readByCar(int carId) {
    final expenses = _isar.expenses.filter().carIdEqualTo(carId).findAllSync();
    return _latestFirst(expenses);
  }

  Future<List<Expense>> byCar(int carId) async => readByCar(carId);

  Expense? readById(int id) => _isar.expenses.getSync(id);

  List<Expense> _latestFirst(List<Expense> expenses) {
    final copy = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    return copy;
  }
}
