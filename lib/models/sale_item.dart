class SaleItemRequest {
  const SaleItemRequest({
    required this.batchId,
    required this.quantityStrips,
  });

  final int batchId;
  final int quantityStrips;
}