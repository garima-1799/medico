class SaleItemRequest {
  const SaleItemRequest({
    required this.medicineId,
    required this.medicineName,
    required this.batchId,
    required this.quantity,
    required this.unitPricePaise,
    required this.stripIds,
  });

  final int medicineId;
  final String medicineName;
  final String batchId;
  final int quantity;
  final int unitPricePaise;
  final List<String> stripIds;

  Map<String, Object?> toJson() => {
    'med_id': medicineId,
    'med_name': medicineName,
    'batch_id': batchId,
    'quantity': quantity,
    'unit_price_paise': unitPricePaise,
    'strip_ids': stripIds,
  };
}