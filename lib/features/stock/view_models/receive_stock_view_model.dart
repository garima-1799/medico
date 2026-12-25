
import 'package:flutter/foundation.dart';

import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';

class ReceiveStockViewModel extends ChangeNotifier {
  ReceiveStockViewModel(
      this._medicineRepository,
      this._batchRepository,
      );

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

  String? validateRequired(String? value) {
    return value == null || value.trim().isEmpty
        ? 'Required'
        : null;
  }

  String? validateQuantity(String? value) {
    final quantity = int.tryParse(value?.trim() ?? '');

    if (quantity == null || quantity <= 0) {
      return 'Enter a quantity greater than zero';
    }

    return null;
  }

  int? _parsePrice(String value) {
    final input = value.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) {
      return null;
    }

    final parts = input.split('.');
    final rupees = int.tryParse(parts[0]);

    if (rupees == null) return null;

    final paise = parts.length == 2
        ? int.parse(parts[1].padRight(2, '0'))
        : 0;

    return rupees * 100 + paise;
  }

  String? validatePrice(String? value) {
    final price = _parsePrice(value ?? '');

    if (price == null) {
      return 'Enter a valid price (e.g. 24.50)';
    }

    return null;
  }

  Future<bool> saveBatch({
    required String batchNumber,
    required DateTime expiryDate,
    required String quantity,
    required String buyPrice,
    required String sellPrice,
  }) async {
    if (_isSaving || _selectedMedicineId == null) {
      return false;
    }

    final parsedQuantity = int.tryParse(quantity.trim());
    final parsedBuyPrice = _parsePrice(buyPrice);
    final parsedSellPrice = _parsePrice(sellPrice);

    if (parsedQuantity == null ||
        parsedQuantity <= 0 ||
        parsedBuyPrice == null ||
        parsedSellPrice == null) {
      _errorMessage = 'Please enter valid batch details.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    var saved = false;

    try {
      await _batchRepository.receiveStock(
        MedicineBatch(
          medicineId: _selectedMedicineId!,
          batchNumber: batchNumber.trim(),
          expiryDate: expiryDate,
          quantityStrips: parsedQuantity,
          buyPricePaise: parsedBuyPrice,
          sellPricePaise: parsedSellPrice,
        ),
      );

      saved = true;
    } catch (_) {
      _errorMessage = 'Could not save the batch.';
    }

    _isSaving = false;
    notifyListeners();

    return saved;
  }
}
