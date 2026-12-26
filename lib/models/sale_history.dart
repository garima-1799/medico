class SaleHistoryItem {
  const SaleHistoryItem({
    required this.saleItemId,
    required this.batchId,
    required this.batchNumber,
    required this.medicineName,
    required this.company,
    required this.quantityStrips,
    required this.unitPricePaise,
  });

  final int saleItemId;
  final int batchId;
  final String batchNumber;
  final String medicineName;
  final String company;
  final int quantityStrips;
  final int unitPricePaise;

  int get totalPaise => quantityStrips * unitPricePaise;
}

class SaleHistory {
  const SaleHistory({
    required this.id,
    required this.dateTime,
    required this.totalPaise,
    required this.patientId,
    required this.patientName,
    required this.patientAge,
    required this.patientPhone,
    this.patientAddress,
    required this.items,
  });

  final int id;
  final DateTime dateTime;
  final int totalPaise;

  final int patientId;
  final String patientName;
  final int patientAge;
  final String patientPhone;
  final String? patientAddress;

  final List<SaleHistoryItem> items;
}