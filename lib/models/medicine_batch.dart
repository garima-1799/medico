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
  });

  final int? id;
  final int medicineId;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantityStrips;
  /// Price snapshots retained per batch for sales and stock valuation.
  final int buyPricePaise;
  final int sellPricePaise;
  final DateTime? purchasedDate;

  factory MedicineBatch.fromMap(Map<String, Object?> map) => MedicineBatch(
        id: (map['id'] as num).toInt(),
        medicineId: (map['medicine_id'] as num).toInt(),
        batchNumber: map['batch_no'] as String,
        expiryDate: DateTime.parse(map['expiry_date'] as String),
        quantityStrips: (map['qty_strips'] as num).toInt(),
        buyPricePaise: (map['buy_price_paise'] as num).toInt(),
        sellPricePaise: (map['sell_price_paise'] as num).toInt(),
        purchasedDate: map['purchased_date'] == null
            ? null
            : DateTime.tryParse(map['purchased_date'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'medicine_id': medicineId,
        'batch_no': batchNumber,
        'expiry_date': expiryDate.toIso8601String().split('T').first,
        'qty_strips': quantityStrips,
        'buy_price_paise': buyPricePaise,
        'sell_price_paise': sellPricePaise,
        'purchased_date': (purchasedDate ?? DateTime.now()).toIso8601String().split('T').first,
      };
}
