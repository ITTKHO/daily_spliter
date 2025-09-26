import 'dart:convert';

class Expense {
  final int? id;
  final String title;
  final String payer;
  final double amount;
  final DateTime date;

  /// รายชื่อคนหารทั้งหมด
  final List<String> participants;

  /// จำนวนเงินที่ "แต่ละคน" จ่ายคืนไปแล้ว (partial payment)
  /// key = ชื่อ, value = จำนวนเงินที่จ่ายแล้ว
  final Map<String, double> paidAmounts;

  /// เวลาที่เคลียร์ครบครั้งแรก (ใช้เพื่อลบอัตโนมัติใน 24 ชม.)
  final DateTime? settledAt;

  Expense({
    this.id,
    required this.title,
    required this.payer,
    required this.amount,
    required this.date,
    required this.participants,
    Map<String, double>? paidAmounts,
    this.settledAt,
  }) : paidAmounts = _normalizedPaid(participants, paidAmounts);

  static Map<String, double> _normalizedPaid(
    List<String> people,
    Map<String, double>? src,
  ) {
    final map = <String, double>{};
    for (final p in people) {
      final v = (src ?? const {})[p] ?? 0.0;
      map[p] = v < 0 ? 0.0 : v.toDouble();
    }
    return map;
  }

  /// เงินที่ต้องจ่าย "ต่อหัว"
  double get splitPerHead =>
      participants.isEmpty ? 0.0 : amount / participants.length;

  /// คงค้างของคนๆ นี้ = หัวละ – ที่จ่ายแล้ว (min/max กันหลุด)
  double remainingOf(String person) {
    final paid = paidAmounts[person] ?? 0.0;
    final remain = splitPerHead - paid;
    // ป้องกันค่าติดลบหลักทศนิยม
    return remain <= 0.009 ? 0.0 : remain;
  }

  bool isPersonSettled(String person) => remainingOf(person) <= 0.0;

  /// คงค้างรวมทั้งรายการ (ผลรวมคงค้างของทุกคน)
  double get remainingAmount {
    double sum = 0.0;
    for (final p in participants) {
      sum += remainingOf(p);
    }
    return sum <= 0.009 ? 0.0 : sum;
  }

  bool get isSettled => remainingAmount <= 0.0;

  Expense copyWith({
    int? id,
    String? title,
    String? payer,
    double? amount,
    DateTime? date,
    List<String>? participants,
    Map<String, double>? paidAmounts,
    DateTime? settledAt,
  }) {
    final newParticipants = participants ?? this.participants;
    final newPaid = paidAmounts ?? this.paidAmounts;
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      payer: payer ?? this.payer,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      participants: newParticipants,
      paidAmounts: _normalizedPaid(newParticipants, newPaid),
      settledAt: settledAt ?? this.settledAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'payer': payer,
      'amount': amount,
      'date': date.toIso8601String(),
      'participants': participants.join(','),

      // เก็บเป็น JSON string
      'paid_amounts': jsonEncode(paidAmounts),

      'settled_at': settledAt?.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    String s(dynamic v) => (v ?? '').toString();

    // participants คั่นด้วย comma
    final parts = s(map['participants']).isEmpty
        ? <String>[]
        : s(map['participants']).split(',').map((e) => e.trim()).toList();

    // paid_amounts เก็บเป็น JSON
    Map<String, double> paid = {};
    try {
      final raw = s(map['paid_amounts']);
      if (raw.isNotEmpty) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        paid = j.map((k, v) => MapEntry(k, (v as num).toDouble()));
      }
    } catch (_) {
      paid = {};
    }

    final sa = s(map['settled_at']);
    return Expense(
      id: map['id'] as int?,
      title: s(map['title']),
      payer: s(map['payer']),
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(s(map['date'])),
      participants: parts,
      paidAmounts: _normalizedPaid(parts, paid),
      settledAt: sa.isEmpty ? null : DateTime.parse(sa),
    );
  }
}
