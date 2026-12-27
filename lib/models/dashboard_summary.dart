
class DashboardSummary {
  const DashboardSummary({
    required this.todaySalesPaise,
    required this.todayBillCount,
    required this.totalMedicineCount,
    required this.totalStockStrips,
    required this.lowStockMedicines,
    required this.expiringBatches,
    required this.expiredBatches,
  });

  final int todaySalesPaise;
  final int todayBillCount;
  final int totalMedicineCount;
  final int totalStockStrips;
  final List<MedicineStockAlert> lowStockMedicines;
  final List<ExpiryBatchAlert> expiringBatches;
  final List<ExpiryBatchAlert> expiredBatches;
}

class MedicineStockAlert {
  const MedicineStockAlert({
    required this.medicineId,
    required this.name,
    required this.company,
    required this.quantity,
    required this.lowStockLevel,
  });

  final int medicineId;
  final String name;
  final String company;
  final int quantity;
  final int lowStockLevel;
}

class ExpiryBatchAlert {
  const ExpiryBatchAlert({
    required this.batchId,
    required this.medicineName,
    required this.company,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
  });

  final int batchId;
  final String medicineName;
  final String company;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
}
