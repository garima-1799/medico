import 'package:flutter/foundation.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';

class AddMedicineViewModel extends ChangeNotifier {
  AddMedicineViewModel(this._repository);

  final MedicineRepository _repository;

  bool _isSaving = false;
  String? _errorMessage;
  bool _disposed = false;

  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  String? validateRequired(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;

  String? validateLowStockLevel(String? value) {
    final level = int.tryParse(value?.trim() ?? '');
    return (level == null || level < 0) ? 'Enter a number, 0 or more' : null;
  }

  /// Returns true when the medicine was saved.
  Future<bool> save({
    required String name,
    required String company,
    required String category,
    required String lowStockLevel,
  }) async {
    if (_isSaving) return false; // Ignore double taps.
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    var saved = false;
    try {
      await _repository.add(
        Medicine(
          name: name.trim(),
          company: company.trim(),
          category: category.trim(),
          lowStockLevel: int.parse(lowStockLevel.trim()),
        ),
      );
      saved = true;
    } on DuplicateMedicineException {
      _errorMessage = 'This medicine from this company already exists.';
    } catch (_) {
      _errorMessage = 'Could not save the medicine.';
    }

    _isSaving = false;
    if (!_disposed) notifyListeners();
    return saved;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
