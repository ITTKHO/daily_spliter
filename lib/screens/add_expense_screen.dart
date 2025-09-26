import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? editing;
  const AddExpenseScreen({super.key, this.editing});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _payer = TextEditingController();
  final _amount = TextEditingController();
  final _participant = TextEditingController();

  final List<String> _participants = [];
  final Set<String> _paid = {};

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _title.text = e.title;
      _payer.text = e.payer;
      _amount.text = e.amount.toStringAsFixed(2);
      _participants.addAll(e.participants);

      // ✅ mark chip เป็น selected ถ้าคนนั้นเคยจ่ายครบ
      final perHead = e.splitPerHead;
      _paid
        ..clear()
        ..addAll(
          e.participants.where(
            (name) => (e.paidAmounts[name] ?? 0) >= perHead - 0.009,
          ),
        );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _payer.dispose();
    _amount.dispose();
    _participant.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'แก้ไขรายการ' : 'เพิ่มรายการ')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'ชื่อรายการ',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกชื่อรายการ' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _payer,
              decoration: const InputDecoration(
                labelText: 'คนจ่าย',
                prefixIcon: Icon(Icons.person),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกชื่อคนจ่าย' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'จำนวนเงินรวม (บาท)',
                prefixIcon: Icon(Icons.payments),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'กรอกจำนวนเงิน';
                final x = double.tryParse(v);
                if (x == null || x <= 0) return 'จำนวนเงินไม่ถูกต้อง';
                return null;
              },
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'รายชื่อคนหาร',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'แก้ไขรายชื่อ (ปากกา)',
                  onPressed: _editParticipants,
                  icon: const Icon(Icons.edit),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _participants
                  .map(
                    (p) => FilterChip(
                      label: Text(p),
                      selected: _paid.contains(p),
                      onSelected: (_) => setState(() {
                        _paid.contains(p) ? _paid.remove(p) : _paid.add(p);
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _participant,
                    decoration: const InputDecoration(
                      hintText: 'เพิ่มชื่อคนหาร',
                      prefixIcon: Icon(Icons.group_add),
                    ),
                    onSubmitted: (_) => _addParticipant(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _addParticipant,
                  icon: const Icon(Icons.add),
                  label: const Text('เพิ่ม'),
                )
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(editing ? 'บันทึกการแก้ไข' : 'บันทึกรายการ'),
            ),
          ],
        ),
      ),
    );
  }

  void _addParticipant() {
    final v = _participant.text.trim();
    if (v.isEmpty) return;
    if (_participants.contains(v)) return;
    setState(() => _participants.add(v));
    _participant.clear();
  }

  void _editParticipants() async {
    final listCtrl = TextEditingController(text: _participants.join(', '));
    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('แก้ไขรายชื่อ (คั่นด้วย , )'),
          content: TextField(controller: listCtrl, maxLines: 3),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () {
                final arr = listCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                setState(() {
                  _participants
                    ..clear()
                    ..addAll(arr);
                  _paid.removeWhere((p) => !_participants.contains(p));
                });
                Navigator.pop(context);
              },
              child: const Text('ตกลง'),
            ),
          ],
        );
      },
    );
  }

  void _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('โปรดเพิ่มรายชื่อคนหารอย่างน้อย 1 คน')),
      );
      return;
    }

    final provider = context.read<ExpenseProvider>();
    final amountVal = double.parse(_amount.text.trim());
    final perHead = amountVal / _participants.length;

    // ✅ ใช้ paidAmounts แทน paidPeople
    final paidMap = {
      for (final name in _participants)
        name: _paid.contains(name) ? perHead : 0.0,
    };

    final e = Expense(
      id: widget.editing?.id,
      title: _title.text.trim(),
      payer: _payer.text.trim(),
      amount: amountVal,
      date: widget.editing?.date ?? DateTime.now(),
      participants: List.from(_participants),
      paidAmounts: paidMap,
      settledAt: widget.editing?.settledAt,
    );

    widget.editing == null
        ? await provider.addExpense(e)
        : await provider.updateExpense(e);

    if (context.mounted) Navigator.pop(context);
  }
}
