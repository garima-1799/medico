import 'dart:convert';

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

  String _batchFilter = '';
  String _expiryFilter = 'all';
  bool _lowStockOnly = false;

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<Map<String, Object?>> get inventoryRows =>
      List.unmodifiable(_inventoryRows);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSearching => _query.trim().isNotEmpty;

  Set<String> _expiryFilters = {};
  Set<String> _quantityFilters = {};

  double _sellingMin = 0;
  double _sellingMax = 1000;
  double _purchaseMin = 0;
  double _purchaseMax = 1000;

  bool get hasActiveFilters =>
      _expiryFilters.isNotEmpty ||
      _quantityFilters.isNotEmpty ||
      _sellingMin > 0 ||
      _sellingMax < 1000 ||
      _purchaseMin > 0 ||
      _purchaseMax < 1000;

  Set<String> get expiryFilters => Set.unmodifiable(_expiryFilters);
  Set<String> get quantityFilters => Set.unmodifiable(_quantityFilters);

  double get sellingMin => _sellingMin;
  double get sellingMax => _sellingMax;
  double get purchaseMin => _purchaseMin;
  double get purchaseMax => _purchaseMax;

  Map<String, double?> _parseRange(RegExpMatch match) {
    final first = double.parse(match.group(2)!);
    final second =
        match.group(3) == null ? first : double.parse(match.group(3)!);

    return {
      'min': first < second ? first : second,
      'max': first > second ? first : second,
    };
  }

  List<Map<String, Object?>> get filteredInventoryRows {
    final text = _query.trim().toLowerCase();
    final today = DateTime.now();

    return _inventoryRows.where((row) {
      final batches = (jsonDecode(
        row['batches_json']?.toString() ?? '[]',
      ) as List)
          .cast<Map<String, dynamic>>();

      final quantity = (row['total_medicine_quantity'] as num?)?.toInt() ?? 0;

      // Search medicine fields and every batch field.
      if (text.isNotEmpty) {
        final searchable = [
          row['medicine_name'],
          row['company'],
          row['category'],
          row['medicine_type'],
          row['medicine_id'],
          ...batches.expand((batch) => [
                batch['batch_id'],
                batch['purchased_date'],
                batch['expiry_date'],
                batch['buy_price_paise'],
                batch['sell_price_paise'],
              ]),
        ].join(' ').toLowerCase();

        if (!searchable.contains(text)) return false;
      }

      // Expiry: match if any batch satisfies the selected filter.
      if (_expiryFilters.isNotEmpty) {
        final matchesExpiry = batches.any((batch) {
          final expiry = DateTime.tryParse('${batch['expiry_date'] ?? ''}');

          if (expiry == null) return false;

          final days = expiry
              .difference(
                DateTime(today.year, today.month, today.day),
              )
              .inDays;

          return _expiryFilters.any((filter) {
            if (filter == 'expired') return days < 0;
            if (filter == '15') return days >= 0 && days <= 15;
            if (filter == '30') return days >= 0 && days <= 30;
            if (filter == '90') return days >= 0 && days <= 90;
            return false;
          });
        });

        if (!matchesExpiry) return false;
      }

      // Quantity is evaluated on total medicine stock.
      if (_quantityFilters.isNotEmpty) {
        final matchesQuantity = _quantityFilters.any((filter) {
          if (filter == 'below30') return quantity < 30;
          if (filter == '30-50') {
            return quantity >= 30 && quantity <= 50;
          }
          if (filter == '50-100') {
            return quantity > 50 && quantity <= 100;
          }
          return false;
        });

        if (!matchesQuantity) return false;
      }

      // Price filters match if any batch satisfies the range.
      if (_sellingMin > 0 || _sellingMax < 1000) {
        final matchesSelling = batches.any((batch) {
          final price =
              ((batch['sell_price_paise'] as num?)?.toDouble() ?? 0) / 100;

          return price >= _sellingMin && price <= _sellingMax;
        });

        if (!matchesSelling) return false;
      }

      if (_purchaseMin > 0 || _purchaseMax < 1000) {
        final matchesPurchase = batches.any((batch) {
          final price =
              ((batch['buy_price_paise'] as num?)?.toDouble() ?? 0) / 100;

          return price >= _purchaseMin && price <= _purchaseMax;
        });

        if (!matchesPurchase) return false;
      }

      return true;
    }).toList();
  }

  void toggleExpiryFilter(String value) {
    if (_expiryFilters.contains(value)) {
      _expiryFilters.remove(value);
    } else {
      _expiryFilters.add(value);
    }
    notifyListeners();
  }

  void toggleQuantityFilter(String value) {
    if (_quantityFilters.contains(value)) {
      _quantityFilters.remove(value);
    } else {
      _quantityFilters.add(value);
    }
    notifyListeners();
  }

  void setSellingPriceRange(double min, double max) {
    _sellingMin = min;
    _sellingMax = max;
    notifyListeners();
  }

  void setPurchasePriceRange(double min, double max) {
    _purchaseMin = min;
    _purchaseMax = max;
    notifyListeners();
  }

  void clearTableFilters() {
    _expiryFilters.clear();
    _quantityFilters.clear();

    _sellingMin = 0;
    _sellingMax = 1000;

    _purchaseMin = 0;
    _purchaseMax = 1000;

    notifyListeners();
  }

  /* void setExpiryFilter(String value) {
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
  }*/

  Future<void> load() async {
    final current = ++_request;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _medicineRepository.getAll(),

        // Do not pass _query here.
        _batchRepository.getInventoryRows(),
      ]);

      if (current != _request || _disposed) return;

      final allMedicines = results[0] as List<Medicine>;

      _inventoryRows = results[1] as List<Map<String, Object?>>;

      // Remove numeric filter expressions before medicine matching.
      final text = _query
          .replaceAll(
            RegExp(
              r'(qty|sell|buy):\d+(?:\.\d+)?(?:-\d+(?:\.\d+)?)?',
              caseSensitive: false,
            ),
            ' ',
          )
          .trim()
          .toLowerCase();

      if (text.isEmpty) {
        _medicines = allMedicines;
      } else {
        _medicines = allMedicines.where((medicine) {
          return medicine.name.toLowerCase().contains(text) ||
              medicine.company.toLowerCase().contains(text) ||
              medicine.category.toLowerCase().contains(text) ||
              medicine.medicineType.toLowerCase().contains(text) ||
              _inventoryRows.any((row) {
                if ((row['medicine_id'] as num?)?.toInt() != medicine.id) {
                  return false;
                }

                final batches = jsonDecode(
                  row['batches_json']?.toString() ?? '[]',
                ) as List;

                return batches.any((batch) =>
                    '${batch['batch_id'] ?? ''}'.toLowerCase().contains(text));
              });
        }).toList();
      }
    } catch (e) {
      if (current != _request || _disposed) return;

      _errorMessage = 'Could not load medicines: $e';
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
