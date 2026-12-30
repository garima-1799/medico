
class MedicineStrip {
  const MedicineStrip({
    this.id,
    required this.stripCode,
    required this.batchId,
    required this.medicineId,
    required this.expiryDate,
    this.status = 'available',
  });

  final int? id;
  final String stripCode;
  final int batchId;
  final int medicineId;
  final DateTime expiryDate;
  final String status;

  factory MedicineStrip.fromMap(Map<String, Object?> map) {
    return MedicineStrip(
      id: (map['id'] as num).toInt(),
      stripCode: map['strip_code'] as String,
      batchId: (map['batch_id'] as num).toInt(),
      medicineId: (map['medicine_id'] as num).toInt(),
      expiryDate: DateTime.parse(map['expiry_date'] as String),
      status: map['status'] as String,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'strip_code': stripCode,
    'batch_id': batchId,
    'medicine_id': medicineId,
    'expiry_date': expiryDate.toIso8601String().split('T').first,
    'status': status,
  };
}
