import 'package:flutter/foundation.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/sales_repository.dart';

import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';
import '../../../models/sale_item.dart';

class CartItem {
  const CartItem({
    required this.medicine,
    required this.batch,
    required this.quantity,
    required this.stripIds,
  });

  final Medicine medicine;
  final MedicineBatch batch;
  final int quantity;
  final List<String> stripIds;

  int get totalPaise => batch.sellPricePaise * quantity;
}

class SellMedicineViewModel extends ChangeNotifier {
  SellMedicineViewModel(
      this._medicineRepository,
      this._batchRepository,
      this._salesRepository,
      );

  final MedicineRepository _medicineRepository;
  final BatchRepository _batchRepository;
  final SalesRepository _salesRepository;

  List<Medicine> _medicines = [];
  List<MedicineBatch> _batches = [];
  final List<CartItem> _cart = [];

  Medicine? _selectedMedicine;
  MedicineBatch? _selectedBatch;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Medicine> get medicines => _medicines;
  List<MedicineBatch> get batches => _batches;
  List<CartItem> get cart => List.unmodifiable(_cart);

  Medicine? get selectedMedicine => _selectedMedicine;
  MedicineBatch? get selectedBatch => _selectedBatch;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  int get totalPaise => _cart.fold(
    0,
        (total, item) => total + item.totalPaise,
  );

  Future<void> loadMedicines() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _medicines = await _medicineRepository.getAll();
    } catch (e) {
      _errorMessage = 'Could not load medicines: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> selectMedicine(int? medicineId) async {
    _selectedMedicine = _medicines
        .where((medicine) => medicine.id == medicineId)
        .firstOrNull;

    _selectedBatch = null;
    _batches = [];

    if (_selectedMedicine == null) {
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _batchRepository.getBatches(
        _selectedMedicine!.id!,
      );

      final today = DateTime.now();

      _batches = result.where((batch) {
        final expiry = batch.expiryDate;
        final expiryDay = DateTime(
          expiry.year,
          expiry.month,
          expiry.day,
        );

        final todayDay = DateTime(
          today.year,
          today.month,
          today.day,
        );

        return batch.quantityStrips > 0 &&
            !expiryDay.isBefore(todayDay);
      }).toList()
        ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    } catch (e) {
      _errorMessage = 'Could not load available batches: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  void selectBatch(int? batchRecordId) {
    _selectedBatch = _batches
        .where((batch) => batch.id == batchRecordId)
        .firstOrNull;

    _selectedStripId = null;
    notifyListeners();
  }
  String? _selectedStripId;

  String? get selectedStripId => _selectedStripId;

  List<String> get availableStripIds {
    final batch = _selectedBatch;
    if (batch == null) return [];

    final selectedIds = _cart
        .where((item) => item.batch.id == batch.id)
        .expand((item) => item.stripIds)
        .toSet();

    return batch.stripIds
        .where((id) => !selectedIds.contains(id))
        .toList();
  }
  void selectStrip(String? stripId) {
    _selectedStripId = stripId;
    notifyListeners();
  }
  void resetSaleForm() {
    _cart.clear();
    _selectedMedicine = null;
    _selectedBatch = null;
    _batches = [];
    _selectedStripId = null;
    _errorMessage = null;
    notifyListeners();
  }

  String? validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? validateAge(String? value) {
    final age = int.tryParse(value?.trim() ?? '');

    if (age == null || age <= 0 || age > 120) {
      return 'Enter a valid age';
    }
    return null;
  }

  String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';

    if (!RegExp(r'^[0-9]{10}$').hasMatch(phone)) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }

  String? validateQuantity(String? value) {
    final quantity = int.tryParse(value?.trim() ?? '');

    if (quantity == null || quantity <= 0) {
      return 'Enter a quantity greater than zero';
    }

    if (_selectedBatch != null &&
        quantity > _selectedBatch!.quantityStrips) {
      return 'Only ${_selectedBatch!.quantityStrips} strips available';
    }

    return null;
  }

  bool addToCart() {
    final medicine = _selectedMedicine;
    final batch = _selectedBatch;
    final stripId = _selectedStripId;

    if (medicine == null || batch == null || stripId == null) {
      _errorMessage = 'Select a medicine, batch and strip ID.';
      notifyListeners();
      return false;
    }

    // Prevent duplicate strip IDs in the bill.
    final alreadyAdded = _cart.any(
          (item) => item.stripIds.contains(stripId),
    );

    if (alreadyAdded) {
      _errorMessage = 'This strip is already added to the bill.';
      notifyListeners();
      return false;
    }

    if (!batch.stripIds.contains(stripId)) {
      _errorMessage = 'This strip is no longer available.';
      notifyListeners();
      return false;
    }

    final existingIndex = _cart.indexWhere(
          (item) => item.batch.id == batch.id,
    );

    if (existingIndex == -1) {
      _cart.add(
        CartItem(
          medicine: medicine,
          batch: batch,
          quantity: 1,
          stripIds: [stripId],
        ),
      );
    } else {
      final existing = _cart[existingIndex];

      _cart[existingIndex] = CartItem(
        medicine: existing.medicine,
        batch: existing.batch,
        quantity: existing.quantity + 1,
        stripIds: [...existing.stripIds, stripId],
      );
    }

    _selectedStripId = null;
    _errorMessage = null;

    notifyListeners();
    return true;
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
    _selectedStripId = null;
    notifyListeners();
  }

  Future<bool> completeSale({
    required String name,
    required String age,
    required String phone,
    required String address,
  }) async {
    if (_isSaving) return false;

    if (_cart.isEmpty) {
      _errorMessage = 'Add at least one medicine.';
      notifyListeners();
      return false;
    }

    final parsedAge = int.tryParse(age.trim());

    if (parsedAge == null || parsedAge <= 0 || parsedAge > 120) {
      _errorMessage = 'Enter a valid patient age.';
      notifyListeners();
      return false;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(phone.trim())) {
      _errorMessage = 'Enter a valid 10-digit phone number.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saleId = await _salesRepository.completeSale(
        patientName: name.trim(),
        age: parsedAge,
        phone: phone.trim(),
        address: address.trim(),
        items: _cart.map((item) {
          return SaleItemRequest(
            medicineId: item.medicine.id!,
            medicineName: item.medicine.name,
            batchId: item.batch.batchNumber,
            quantity: item.quantity,
            unitPricePaise: item.batch.sellPricePaise,
            stripIds: item.stripIds,
          );
        }).toList(),
      );

      _cart.clear();
      return saleId > 0;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}