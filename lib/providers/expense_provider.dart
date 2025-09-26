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
    }
    _checkAndMarkSettled(e);
    notifyListeners();
  }

  /// ✅ ปรับ “ยอดที่จ่ายแล้ว” ของบุคคลแบบกำหนดจำนวน
  Future<void> setPersonPaid(Expense e, String person, double amount) async {
    final i = _expenses.indexWhere((x) => x.id == e.id);
    if (i == -1) return;
    final sp = _expenses[i].splitPerHead;
    final normalized = amount.isNaN ? 0.0 : amount;
    final clamped = normalized.clamp(0.0, sp).toDouble();
    final map = Map<String, double>.from(_expenses[i].paidAmounts);
    map[person] = clamped;
    final updated = _expenses[i].copyWith(paidAmounts: map);
    await updateExpense(updated);
  }

  /// ✅ สลับ “เช็คถูก” รายคน: ถ้าไม่ครบ → ตั้ง = หัวละ, ถ้าครบแล้ว → 0
  Future<void> togglePersonSettled(Expense e, String person) async {
    final i = _expenses.indexWhere((x) => x.id == e.id);
    if (i == -1) return;
    final sp = _expenses[i].splitPerHead;
    final paidNow = _expenses[i].paidAmounts[person] ?? 0.0;
    final next = (paidNow >= sp - 0.009) ? 0.0 : sp;
    await setPersonPaid(e, person, next);
  }

  /// ✅ จ่ายครบทุกคน (เช็คถูกเพื่อจ่ายทั้งหมด)
  Future<void> markAllPaid(Expense e) async {
    final i = _expenses.indexWhere((x) => x.id == e.id);
    if (i == -1) return;
    final sp = _expenses[i].splitPerHead;
    final map = {for (final p in _expenses[i].participants) p: sp};
    final updated = _expenses[i].copyWith(paidAmounts: map);
    await updateExpense(updated);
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
