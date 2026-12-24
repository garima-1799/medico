class Medicine {
  const Medicine({
    this.id,
    required this.name,
    required this.company,
    required this.category,
    this.lowStockLevel = defaultLowStockLevel,
  });

  static const defaultLowStockLevel = 30;

  /// Null until the medicine has been saved.
  final int? id;
  final String name;
  final String company;
  final String category;

  /// In strips.
  final int lowStockLevel;

  factory Medicine.fromMap(Map<String, Object?> map) => Medicine(
        id: map['id'] as int,
        name: map['name'] as String,
        company: map['company'] as String,
        category: map['category'] as String,
        lowStockLevel: map['low_stock_level'] as int,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'company': company,
        'category': category,
        'low_stock_level': lowStockLevel,
      };
}
