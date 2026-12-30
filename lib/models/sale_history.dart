class SaleHistoryItem {
  const SaleHistoryItem({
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

  int get totalPaise => quantity * unitPricePaise;
}

class SaleHistory {
  const SaleHistory({
    required this.id,
    required this.dateTime,
    required this.totalPaise,
    required this.patientName,
    required this.patientAge,
    required this.patientPhone,
    this.patientAddress,
    required this.items,
  });

  final int id;
  final DateTime dateTime;
  final int totalPaise;

  final String patientName;
  final int patientAge;
  final String patientPhone;
  final String? patientAddress;

  final List<SaleHistoryItem> items;
}