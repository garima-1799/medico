import 'package:flutter/foundation.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';

class ReceiveStockViewModel extends ChangeNotifier {
  ReceiveStockViewModel(this._medicineRepository, this._batchRepository);
  final MedicineRepository _medicineRepository;
  final BatchRepository _batchRepository;
  List<Medicine> _medicines = [];
  int? _selectedMedicineId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Medicine> get medicines => _medicines;
  int? get selectedMedicineId => _selectedMedicineId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  Medicine? get selectedMedicine {
    for (final medicine in _medicines) {
      if (medicine.id == _selectedMedicineId) return medicine;
    }
    return null;
  }

  Future<void> loadMedicines() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _medicines = await _medicineRepository.getAll();
    } catch (_) {
      _errorMessage = 'Could not load medicines.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void selectMedicine(int? id) {
    _selectedMedicineId = id;
    notifyListeners();
  }

  String? validateRequired(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
  String? validateQuantity(String? value) {
    final quantity = int.tryParse(value?.trim() ?? '');
    return quantity == null || quantity <= 0
        ? 'Enter a quantity greater than zero'
        : null;
  }

  Future<bool> saveBatch(
      {required String batchNumber,
      required DateTime expiryDate,
      required String quantity}) async {
    final medicine = selectedMedicine;
    final parsedQuantity = int.tryParse(quantity.trim());
    if (_isSaving ||
        medicine == null ||
        parsedQuantity == null ||
        parsedQuantity <= 0) {
      _errorMessage = 'Select a medicine and enter a valid quantity.';
      notifyListeners();
      return false;
    }
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    var saved = false;
    try {
      await _batchRepository.receiveStock(MedicineBatch(
        medicineId: medicine.id!,
        batchNumber: batchNumber.trim(),
        expiryDate: expiryDate,
        purchasedDate: DateTime.now(),
        quantityStrips: parsedQuantity,
        buyPricePaise: medicine.purchasePricePaise,
        sellPricePaise: medicine.sellingPricePaise,
      ));
      saved = true;
    } catch (_) {
      _errorMessage = 'Could not save the batch.';
    }
    _isSaving = false;
    notifyListeners();
    return saved;
  }
}
