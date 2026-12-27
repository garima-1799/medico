class Medicine {
  const Medicine({
    this.id,
    required this.name,
    required this.company,
    required this.category,
    this.medicineType = 'Other',
    this.purchasePricePaise = 0,
    this.sellingPricePaise = 0,
    this.lowStockLevel = defaultLowStockLevel,
  });

  static const defaultLowStockLevel = 30;

  final int? id;
  final String name;
  final String company;
  /// Therapeutic category, e.g. Analgesic or Antibiotic.
  final String category;
  /// Physical dosage form, e.g. Tablet, Syrup or Capsule.
  final String medicineType;
  final int purchasePricePaise;
  final int sellingPricePaise;
  final int lowStockLevel;

  factory Medicine.fromMap(Map<String, Object?> map) => Medicine(
        id: (map['id'] as num).toInt(),
        name: map['name'] as String,
        company: map['company'] as String,
        category: map['category'] as String,
        medicineType: (map['medicine_type'] as String?) ?? 'Other',
        purchasePricePaise: (map['purchase_price_paise'] as num?)?.toInt() ?? 0,
        sellingPricePaise: (map['selling_price_paise'] as num?)?.toInt() ?? 0,
        lowStockLevel: (map['low_stock_level'] as num?)?.toInt() ?? defaultLowStockLevel,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'company': company,
        'category': category,
        'medicine_type': medicineType,
        'purchase_price_paise': purchasePricePaise,
        'selling_price_paise': sellingPricePaise,
        'low_stock_level': lowStockLevel,
      };
}
