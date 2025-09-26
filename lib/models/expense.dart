class Expense {
  final int? id;
  final String title;
  final String payer;
  final double amount;
  final DateTime date;
  final List<String> participants;
  final Set<String> paidPeople;
  final DateTime? settledAt; // เวลาที่เคลียร์ครบครั้งแรก

  Expense({
    this.id,
    required this.title,
    required this.payer,
    required this.amount,
    required this.date,
    required this.participants,
    Set<String>? paidPeople,
    this.settledAt,
  }) : paidPeople = paidPeople ?? {};

  double get splitPerHead =>
      participants.isEmpty ? 0 : amount / participants.length;

  double get remainingAmount =>
      amount - (splitPerHead * paidPeople.length.clamp(0, participants.length));

  bool get isSettled => remainingAmount <= 0.0001;

  Expense copyWith({
    int? id,
    String? title,
    String? payer,
    double? amount,
    DateTime? date,
    List<String>? participants,
    Set<String>? paidPeople,
    DateTime? settledAt,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      payer: payer ?? this.payer,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      participants: participants ?? this.participants,
      paidPeople: paidPeople ?? this.paidPeople,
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
      'paid_people': paidPeople.join(','),
      'settled_at': settledAt?.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    String _s(dynamic v) => (v ?? '').toString();
    final parts = _s(map['participants']);
    final paid = _s(map['paid_people']);
    final sa = map['settled_at'];
    return Expense(
      id: map['id'] as int?,
      title: _s(map['title']),
      payer: _s(map['payer']),
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(_s(map['date'])),
      participants: parts.isEmpty ? [] : parts.split(',').map((e) => e.trim()).toList(),
      paidPeople: paid.isEmpty ? {} : paid.split(',').map((e) => e.trim()).toSet(),
      settledAt: (sa == null || _s(sa).isEmpty) ? null : DateTime.parse(_s(sa)),
    );
  }
}
