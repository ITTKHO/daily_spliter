import 'dart:async';
import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../core/db/expense_db.dart';

class ExpenseProvider extends ChangeNotifier {
  List<Expense> _expenses = [];
  Timer? _purgeTimer;

  List<Expense> get expenses => _expenses;

  Future<void> loadExpenses() async {
    _expenses = await ExpenseDB.instance.getAllExpenses();
    await _purgeOldSettled();
    _startAutoPurge();
    notifyListeners();
  }

  Future<void> addExpense(Expense e) async {
    final id = await ExpenseDB.instance.insertExpense(e);
    _expenses = [e.copyWith(id: id), ..._expenses];
    notifyListeners();
  }

  Future<void> updateExpense(Expense e) async {
    if (e.id != null) {
      await ExpenseDB.instance.updateExpense(e);
      final i = _expenses.indexWhere((x) => x.id == e.id);
      if (i != -1) _expenses[i] = e;
    } else {
      // fallback เทียบ title+date (กรณี mock)
      final i = _expenses.indexWhere(
        (x) => x.title == e.title && x.date == e.date,
      );
      if (i != -1) {
        _expenses[i] = e.copyWith(id: _expenses[i].id);
        await ExpenseDB.instance.updateExpense(_expenses[i]);
      }
    }
    _checkAndMarkSettled(e);
    notifyListeners();
  }

  Future<void> togglePaid(Expense e, String person) async {
    final set = {...e.paidPeople};
    set.contains(person) ? set.remove(person) : set.add(person);
    await updateExpense(e.copyWith(paidPeople: set));
  }

  Future<void> markAllPaid(Expense e) async {
    await updateExpense(e.copyWith(paidPeople: e.participants.toSet()));
  }

  Future<void> removeExpense(Expense e) async {
    if (e.id != null) {
      await ExpenseDB.instance.deleteExpense(e.id!);
    }
    _expenses.removeWhere((x) => x.id == e.id);
    notifyListeners();
  }

  // ===== Helpers =====

  void _checkAndMarkSettled(Expense e) async {
    final idx = _expenses.indexWhere((x) => x.id == e.id);
    if (idx == -1) return;
    final current = _expenses[idx];
    if (current.isSettled && current.settledAt == null) {
      final updated = current.copyWith(settledAt: DateTime.now());
      _expenses[idx] = updated;
      await ExpenseDB.instance.updateExpense(updated);
    }
  }

  Future<void> _purgeOldSettled() async {
    final removed = await ExpenseDB.instance.purgeOldSettled();
    if (removed > 0) {
      _expenses = await ExpenseDB.instance.getAllExpenses();
    }
  }

  void _startAutoPurge() {
    _purgeTimer?.cancel();
    _purgeTimer = Timer.periodic(const Duration(minutes: 15), (_) async {
      final before = _expenses.length;
      await _purgeOldSettled();
      if (_expenses.length != before) notifyListeners();
    });
  }

  @override
  void dispose() {
    _purgeTimer?.cancel();
    super.dispose();
  }
}
