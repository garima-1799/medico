
import 'package:flutter/material.dart';

import '../../../data/repositories/sales_repository.dart';
import '../../../models/sale_history.dart';

class SalesHistoryViewModel extends ChangeNotifier {
  SalesHistoryViewModel(this._salesRepository);

  final SalesRepository _salesRepository;

  List<SaleHistory> _sales = [];

  bool _isLoading = false;
  String? _errorMessage;

  List<SaleHistory> get sales => _sales;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadSalesHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sales = await _salesRepository.getSalesHistory();
    } catch (e) {
      _errorMessage = 'Unable to load sales history: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SaleHistory?> getSaleDetails(int saleId) async {
    try {
      return await _salesRepository.getSaleDetails(saleId);
    } catch (e) {
      _errorMessage = 'Unable to load sale details: $e';
      notifyListeners();
      return null;
    }
  }

  Future<void> refresh() async {
    await loadSalesHistory();
  }
}
