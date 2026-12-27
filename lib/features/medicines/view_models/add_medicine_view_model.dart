import 'package:flutter/foundation.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';

class AddMedicineViewModel extends ChangeNotifier {
  AddMedicineViewModel(this._repository);
  final MedicineRepository _repository;
  bool _isSaving = false;
  String? _errorMessage;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  String? validateRequired(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  int? _parsePrice(String value) {
    final input = value.trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) return null;
    final parts = input.split('.');
    final rupees = int.tryParse(parts.first);
    if (rupees == null) return null;
    final paise = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
    return rupees * 100 + paise;
  }

  String? validatePrice(String? value) => _parsePrice(value ?? '') == null
      ? 'Enter a valid price (e.g. 24.50)' : null;

  Future<bool> save({
    required String name,
    required String company,
    required String medicineType,
    required String category,
    required String purchasePrice,
    required String sellingPrice,
  }) async {
    if (_isSaving) return false;
    final buy = _parsePrice(purchasePrice);
    final sell = _parsePrice(sellingPrice);
    if (buy == null || sell == null) {
      _errorMessage = 'Enter valid purchase and selling prices.';
      notifyListeners();
      return false;
    }
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    var saved = false;
    try {
      await _repository.add(Medicine(
        name: name.trim(), company: company.trim(),
        medicineType: medicineType, category: category,
        purchasePricePaise: buy, sellingPricePaise: sell,
      ));
      saved = true;
    } on DuplicateMedicineException {
      _errorMessage = 'This medicine from this company already exists.';
    } catch (_) {
      _errorMessage = 'Could not save the medicine.';
    }
    _isSaving = false;
    notifyListeners();
    return saved;
  }
}
