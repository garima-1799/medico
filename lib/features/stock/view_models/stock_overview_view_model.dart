
import 'package:flutter/material.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';

class StockItem {
  final Medicine medicine;
  final MedicineBatch batch;

  const StockItem({
    required this.medicine,
    required this.batch,
  });

  bool get isExpired {
    final today = DateTime.now();
    final expiry = DateTime(
      batch.expiryDate.year,
      batch.expiryDate.month,
      1,
    );

    final currentMonth = DateTime(today.year, today.month, 1);

    return expiry.isBefore(currentMonth);
  }

  bool get isExpiringSoon {
    if (isExpired) return false;

    final today = DateTime.now();
    final expiry = DateTime(
      batch.expiryDate.year,
      batch.expiryDate.month,
      1,
    );

    final difference = expiry.difference(
      DateTime(today.year, today.month, 1),
    ).inDays;

    return difference <= 90;
  }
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

  int get totalStrips => _stockItems.fold(
    0,
        (total, item) => total + item.batch.quantityStrips,
  );

  int get totalBatches => _stockItems.length;

  int get expiredBatches =>
      _stockItems.where((item) => item.isExpired).length;

  int get expiringSoonBatches =>
      _stockItems.where((item) => item.isExpiringSoon).length;

  Future<void> loadStock() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final medicines = await _medicineRepository.getAll();

      final items = <StockItem>[];

      for (final medicine in medicines) {
        final batches = await _batchRepository.getBatches(
          medicine.id!,
        );

        for (final batch in batches) {
          items.add(
            StockItem(
              medicine: medicine,
              batch: batch,
            ),
          );
        }
      }

      // Expired batches appear last.
      items.sort((a, b) {
        return a.batch.expiryDate.compareTo(
          b.batch.expiryDate,
        );
      });

      _stockItems = items;
    } catch (e) {
      _errorMessage = 'Unable to load stock details.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
