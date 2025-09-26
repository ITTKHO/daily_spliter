import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../utils/format.dart';

class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;
  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final e = p.expenses.firstWhere(
      (x) => x.id == expense.id,
      orElse: () => expense,
    );

    final isSettled = e.isSettled;
    final remain = e.remainingAmount;

    return Scaffold(
      appBar: AppBar(
        title: Text(e.title),
        actions: [
          IconButton(
            tooltip: 'เช็คถูกเพื่อจ่ายทั้งหมด',
            onPressed: () => p.markAllPaid(e),
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('คนจ่าย: ${e.payer}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('ยอดรวม: ${thb(e.amount)}'),
                  Text('หัวละ: ${thb(e.splitPerHead)}'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isSettled ? Colors.green : Colors.red).withOpacity(.12),
                      border: Border.all(color: isSettled ? Colors.green : Colors.red),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isSettled ? 'คงค้าง ฿0' : 'คงค้าง ${thb(remain)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: (isSettled ? Colors.green : Colors.red)[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text('รายชื่อผู้มีส่วนร่วม', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('ปากกา = แก้ยอดที่จ่ายแล้ว • ติ๊ก = จ่ายครบ/ไม่ครบ'),
                ),
                const Divider(height: 1),

                ...e.participants.map((name) {
                  final paid = e.paidAmounts[name] ?? 0.0;
                  final remainP = e.remainingOf(name);
                  final settled = remainP <= 0.0;

                  return ListTile(
                    leading: Checkbox(
                      value: settled,
                      onChanged: (_) =>
                          context.read<ExpenseProvider>().togglePersonSettled(e, name),
                    ),
                    title: Text(name),
                    subtitle: Text(
                      settled
                        ? 'คงค้าง ฿0'
                        : 'จ่ายแล้ว ${thb(paid)} | คงค้าง ${thb(remainP)}',
                      style: TextStyle(color: settled ? Colors.green : Colors.red),
                    ),
                    trailing: IconButton(
                      tooltip: 'แก้ไขจำนวนเงินที่จ่ายแล้ว',
                      icon: const Icon(Icons.edit),
                      onPressed: () => _editPaidDialog(context, e, name, paid),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.read<ExpenseProvider>().markAllPaid(e),
                  icon: const Icon(Icons.done_all),
                  label: const Text('เช็คถูกเพื่อจ่ายทั้งหมด'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editPaidDialog(BuildContext context, Expense e, String person, double current) {
    final ctrl = TextEditingController(text: current.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('แก้ไขจำนวนเงิน (${person})'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'จำนวนที่จ่ายแล้ว (บาท)',
            prefixIcon: Icon(Icons.payments),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () async {
              final parsed = double.tryParse(ctrl.text.replaceAll(',', '')) ?? 0.0;
              await context.read<ExpenseProvider>().setPersonPaid(e, person, parsed);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
  }
}
