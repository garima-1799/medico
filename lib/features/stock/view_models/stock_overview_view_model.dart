import 'package:flutter/material.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../models/medicine.dart';

class StockItem {
  final Medicine medicine;
  final int totalQuantity;
  final int batchCount;

  StockItem({
    required this.medicine,
    required this.totalQuantity,
    required this.batchCount,
  });

  bool get isLowStock => totalQuantity <= medicine.lowStockLevel;
}

class StockOverviewViewModel extends ChangeNotifier {
  final MedicineRepository _medicineRepository;
  final BatchRepository _batchRepository;

  StockOverviewViewModel(
      this._medicineRepository,
      this._batchRepository,
      );

  List<StockItem> _stockItems = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<StockItem> get stockItems => _stockItems;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadStock() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final medicines = await _medicineRepository.getAll();

      final items = await Future.wait(
        medicines.map((medicine) async {
          final batches = await _batchRepository.getBatches(medicine.id!);

          final totalQuantity = batches.fold<int>(
            0,
                (total, batch) => total + batch.quantityStrips,
          );

          return StockItem(
            medicine: medicine,
            totalQuantity: totalQuantity,
            batchCount: batches.length,
          );
        }),
      );

      _stockItems = items;
    } catch (e) {
      _errorMessage = 'Unable to load stock details.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}