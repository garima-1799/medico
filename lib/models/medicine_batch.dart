import 'dart:convert';

class MedicineBatch {
  const MedicineBatch({
    this.id,
    required this.medicineId,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantityStrips,
    required this.buyPricePaise,
    required this.sellPricePaise,
    this.purchasedDate,
    this.purchasedQuantity,
    this.stripIds = const [],
  });

  final int? id;
  final int medicineId;
  final String batchNumber;
  final DateTime expiryDate;

  /// Current available quantity. Kept as quantityStrips for existing UI use.
  final int quantityStrips;

  /// Original quantity received for this batch.
  final int? purchasedQuantity;

  /// IDs of currently available strips.
  final List<String> stripIds;

  final int buyPricePaise;
  final int sellPricePaise;
  final DateTime? purchasedDate;

  int get availableQuantity => quantityStrips;

  int get originalPurchasedQuantity =>
      purchasedQuantity ?? quantityStrips;

  factory MedicineBatch.fromMap(Map<String, Object?> map) {
    final decoded = jsonDecode(map['strip_ids'] as String) as List<dynamic>;

    return MedicineBatch(
      id: (map['id'] as num).toInt(),
      medicineId: (map['med_id'] as num).toInt(),
      batchNumber: map['batch_id'] as String,
      expiryDate: DateTime.parse(map['expiry_date'] as String),
      purchasedDate: DateTime.parse(map['purchased_date'] as String),
      quantityStrips:
      (map['available_quantity'] as num).toInt(),
      purchasedQuantity:
      (map['purchased_quantity'] as num).toInt(),
      stripIds: decoded.map((value) => value.toString()).toList(),
      buyPricePaise:
      (map['buy_price_paise'] as num?)?.toInt() ?? 0,
      sellPricePaise:
      (map['sell_price_paise'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'med_id': medicineId,
    'batch_id': batchNumber,
    'expiry_date': expiryDate.toIso8601String().split('T').first,
    'purchased_date': (purchasedDate ?? DateTime.now())
        .toIso8601String()
        .split('T')
        .first,
    'purchased_quantity': originalPurchasedQuantity,
    'available_quantity': quantityStrips,
    'strip_ids': jsonEncode(stripIds),
    'buy_price_paise': buyPricePaise,
    'sell_price_paise': sellPricePaise,
  };
}