import 'package:flutter/foundation.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';

class MedicineListViewModel extends ChangeNotifier {
  MedicineListViewModel(this._repository);

  final MedicineRepository _repository;

  List<Medicine> _medicines = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _query = '';
  int _latestRequest = 0;
  bool _disposed = false;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSearching => _query.trim().isNotEmpty;

  Future<void> load() async {
    final request = ++_latestRequest;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getAll(query: _query);
      // A newer search has started, so this result is stale.
      if (request != _latestRequest || _disposed) return;
      _medicines = result;
    } catch (_) {
      if (request != _latestRequest || _disposed) return;
      _errorMessage = 'Could not load medicines.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> search(String query) {
    _query = query;
    return load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
