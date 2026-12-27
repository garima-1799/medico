import 'package:flutter/foundation.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../models/medicine.dart';

class MedicineListViewModel extends ChangeNotifier {
  MedicineListViewModel(this._medicineRepository, this._batchRepository);
  final MedicineRepository _medicineRepository;
  final BatchRepository _batchRepository;
  List<Medicine> _medicines = [];
  List<Map<String, Object?>> _inventoryRows = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _query = '';
  int _request = 0;
  bool _disposed = false;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<Map<String, Object?>> get inventoryRows => List.unmodifiable(_inventoryRows);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSearching => _query.trim().isNotEmpty;

  Future<void> load() async {
    final current = ++_request;
    _isLoading = true; _errorMessage = null; notifyListeners();
    try {
      final results = await Future.wait([
        _medicineRepository.getAll(query: _query),
        _batchRepository.getInventoryRows(query: _query),
      ]);
      if (current != _request || _disposed) return;
      _medicines = results[0] as List<Medicine>;
      _inventoryRows = results[1] as List<Map<String, Object?>>;
    } catch (_) {
      if (current != _request || _disposed) return;
      _errorMessage = 'Could not load medicines.';
    }
    _isLoading = false; notifyListeners();
  }

  Future<void> search(String query) { _query = query; return load(); }
  @override
  void dispose() { _disposed = true; super.dispose(); }
}
