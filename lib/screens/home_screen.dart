import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/format.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import 'add_expense_screen.dart';
import 'expense_detail_screen.dart';
import '../widgets/expense_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final items = provider.expenses;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Expense Split')),
      body: items.isEmpty
          ? const Center(child: Text('ยังไม่มีรายการค่าใช้จ่าย'))
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final e = items[i];
                return ExpenseCard(
                  expense: e,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ExpenseDetailScreen(expense: e)),
                  ),
                  onEdit: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AddExpenseScreen(editing: e)),
                    );
                  },
                  onMarkAllPaid: () => provider.markAllPaid(e),
                  rightBadgeText: e.isSettled ? 'คงค้าง ฿0' : 'คงค้าง ${thb(e.remainingAmount)}',
                  rightBadgeSettled: e.isSettled,
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มรายการ'),
      ),
    );
  }
}
