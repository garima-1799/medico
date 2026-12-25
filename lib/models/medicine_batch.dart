
class MedicineBatch {
  const MedicineBatch({
    this.id,
    required this.medicineId,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantityStrips,
    required this.buyPricePaise,
    required this.sellPricePaise,
  });

  final int? id;
  final int medicineId;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantityStrips;
  final int buyPricePaise;
  final int sellPricePaise;

  factory MedicineBatch.fromMap(Map<String, Object?> map) {
    return MedicineBatch(
      id: map['id'] as int,
      medicineId: map['medicine_id'] as int,
      batchNumber: map['batch_no'] as String,
      expiryDate: DateTime.parse(map['expiry_date'] as String),
      quantityStrips: map['qty_strips'] as int,
      buyPricePaise: map['buy_price_paise'] as int,
      sellPricePaise: map['sell_price_paise'] as int,
    );
  }

  Map<String, Object?> toMap() {
    final date = expiryDate.toIso8601String().split('T').first;

    return {
      if (id != null) 'id': id,
      'medicine_id': medicineId,
      'batch_no': batchNumber,
      'expiry_date': date,
      'qty_strips': quantityStrips,
      'buy_price_paise': buyPricePaise,
      'sell_price_paise': sellPricePaise,
    };
  }
}
