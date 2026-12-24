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

  /// Returns true when the medicine is saved successfully.
  Future<bool> save({
    required String name,
    required String company,
    required String category,
  }) async {
    if (_isSaving) return false;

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
        ),
      );
      saved = true;
    } on DuplicateMedicineException {
      _errorMessage =
      'This medicine from this company already exists.';
    } catch (_) {
      _errorMessage = 'Could not save the medicine.';
    }

    _isSaving = false;

    if (!_disposed) {
      notifyListeners();
    }

    return saved;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
