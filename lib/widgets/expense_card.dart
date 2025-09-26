import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../utils/format.dart';

class ExpenseCard extends StatefulWidget {
  final Expense expense;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onMarkAllPaid;
  final String rightBadgeText;
  final bool rightBadgeSettled;

  const ExpenseCard({
    super.key,
    required this.expense,
    required this.onTap,
    required this.onEdit,
    required this.onMarkAllPaid,
    required this.rightBadgeText,
    required this.rightBadgeSettled,
  });

  @override
  State<ExpenseCard> createState() => _ExpenseCardState();
}

class _ExpenseCardState extends State<ExpenseCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.expense;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        transform:
            _hover ? (Matrix4.identity()..translate(0.0, -2.0)) : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: _hover
              ? [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                    color: Colors.black.withOpacity(0.08),
                  )
                ]
              : [],
        ),
        child: Card(
          elevation: 0,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Avatar Gradient
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      e.participants.length.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Title & sub
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('คนจ่าย: ${e.payer} • หัวละ ${thb(e.splitPerHead)}'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Right badge + buttons
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _RightBadge(
                        text: widget.rightBadgeText,
                        settled: widget.rightBadgeSettled,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'แก้ไข',
                            onPressed: widget.onEdit,
                            icon: const Icon(Icons.edit),
                          ),
                          IconButton.filled(
                            tooltip: 'เช็คถูกเพื่อจ่ายทั้งหมด',
                            onPressed: widget.onMarkAllPaid,
                            icon: const Icon(Icons.done_all),
                          ),
                          _SharePopup(expense: e),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RightBadge extends StatelessWidget {
  final String text;
  final bool settled;
  const _RightBadge({required this.text, required this.settled});

  @override
  Widget build(BuildContext context) {
    final color = settled ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(color: color[700], fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _SharePopup extends StatelessWidget {
  final Expense expense;
  const _SharePopup({required this.expense});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'แชร์',
      icon: const Icon(Icons.ios_share),
      onPressed: () {
        showDialog(
          context: context,
          builder: (_) => Dialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('แชร์สรุปรายการ',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Theme.of(context).colorScheme.surfaceVariant,
                  ),
                  child: Text(
                    _shareText(expense),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('ตกลง'),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }

  /// เวอร์ชันใหม่: ใช้ paidAmounts แทน paidPeople
  String _shareText(Expense e) {
    final perHead = e.splitPerHead;

    // คนที่ "จ่ายครบ" คือ paidAmounts[name] >= perHead - tolerance
    final paidNames = e.participants
        .where((name) => (e.paidAmounts[name] ?? 0) >= perHead - 0.009)
        .join(', ');

    // ผู้ค้าง = คนที่ remainingOf(name) > 0
    final remainNames = e.participants
        .where((name) => e.remainingOf(name) > 0.009)
        .join(', ');

    return 'รายการ: ${e.title}'
        '\nคนจ่าย: ${e.payer}'
        '\nยอดรวม: ${thb(e.amount)}'
        '\nหัวละ: ${thb(perHead)}'
        '\nจ่ายครบ: ${paidNames.isEmpty ? "-" : paidNames}'
        '\nคงค้างรวม: ${thb(e.remainingAmount)}'
        '\nผู้ค้าง: ${remainNames.isEmpty ? "-" : remainNames}';
  }
}
