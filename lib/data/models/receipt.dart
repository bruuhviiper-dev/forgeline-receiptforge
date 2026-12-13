class Receipt {
  final String id;
  final String merchant;
  final double amount;
  final String currency;
  final DateTime date;
  final String category;
  final String? notes;
  final String? imagePath;
  final DateTime createdAt;

  const Receipt({
    required this.id,
    required this.merchant,
    required this.amount,
    required this.currency,
    required this.date,
    required this.category,
    this.notes,
    this.imagePath,
    required this.createdAt,
  });

  static const List<String> categories = [
    'Food & Dining',
    'Transport',
    'Shopping',
    'Entertainment',
    'Health',
    'Travel',
    'Utilities',
    'Other',
  ];

  Receipt copyWith({
    String? merchant,
    double? amount,
    String? currency,
    DateTime? date,
    String? category,
    String? notes,
    String? imagePath,
  }) => Receipt(
    id: id,
    merchant: merchant ?? this.merchant,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    date: date ?? this.date,
    category: category ?? this.category,
    notes: notes ?? this.notes,
    imagePath: imagePath ?? this.imagePath,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'merchant': merchant,
    'amount': amount,
    'currency': currency,
    'date': date.toIso8601String(),
    'category': category,
    'notes': notes,
    'image_path': imagePath,
    'created_at': createdAt.toIso8601String(),
  };

  factory Receipt.fromMap(Map<String, dynamic> m) => Receipt(
    id: m['id'] as String,
    merchant: m['merchant'] as String,
    amount: (m['amount'] as num).toDouble(),
    currency: m['currency'] as String,
    date: DateTime.parse(m['date'] as String),
    category: m['category'] as String,
    notes: m['notes'] as String?,
    imagePath: m['image_path'] as String?,
    createdAt: DateTime.parse(m['created_at'] as String),
  );
}
