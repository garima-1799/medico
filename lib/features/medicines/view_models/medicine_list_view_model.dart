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
  String _batchFilter = '';
  String _expiryFilter = 'all';
  bool _lowStockOnly = false;

  String get expiryFilter => _expiryFilter;
  String get batchFilter => _batchFilter;
  bool get lowStockOnly => _lowStockOnly;

  List<Map<String, Object?>> get filteredInventoryRows {
    final today = DateTime.now();

    return _inventoryRows.where((row) {
      // Batch ID filter
      if (_batchFilter.isNotEmpty) {
        final batchId = '${row['batch_id'] ?? ''}'.toLowerCase();
        if (!batchId.contains(_batchFilter.toLowerCase())) {
          return false;
        }
      }

      // Expiry filter
      final expiry = DateTime.tryParse(
        '${row['expiry_date'] ?? ''}',
      );

      if (_expiryFilter != 'all') {
        if (expiry == null) return false;

        final days = expiry.difference(
          DateTime(today.year, today.month, today.day),
        ).inDays;

        if (_expiryFilter == 'expired' && days >= 0) return false;
        if (_expiryFilter == '30' && (days < 0 || days > 30)) return false;
        if (_expiryFilter == '90' && (days < 0 || days > 90)) return false;
      }

      // Low stock filter
      if (_lowStockOnly) {
        final total = (row['total_medicine_quantity'] as num?)?.toInt() ?? 0;
        final limit = (row['low_stock_level'] as num?)?.toInt() ?? 30;

        if (total > limit) return false;
      }

      return true;
    }).toList();
  }

  void setBatchFilter(String value) {
    _batchFilter = value.trim();
    notifyListeners();
  }

  void setExpiryFilter(String value) {
    _expiryFilter = value;
    notifyListeners();
  }

  void setLowStockFilter(bool value) {
    _lowStockOnly = value;
    notifyListeners();
  }

  void clearTableFilters() {
    _batchFilter = '';
    _expiryFilter = 'all';
    _lowStockOnly = false;
    notifyListeners();
  }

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
