
import 'package:flutter/foundation.dart';

import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/patient_repository.dart';
import '../../../data/repositories/sales_repository.dart';

import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';
import '../../../models/patient.dart';
import '../../../models/sale_item.dart';

class CartItem {
  const CartItem({
    required this.medicine,
    required this.batch,
    required this.quantity,
  });

  final Medicine medicine;
  final MedicineBatch batch;
  final int quantity;

  int get totalPaise => batch.sellPricePaise * quantity;
}

class SellMedicineViewModel extends ChangeNotifier {
  SellMedicineViewModel(
      this._medicineRepository,
      this._batchRepository,
      this._patientRepository,
      this._salesRepository,
      );

  final MedicineRepository _medicineRepository;
  final BatchRepository _batchRepository;
  final PatientRepository _patientRepository;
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
    } catch (_) {
      _errorMessage = 'Could not load medicines.';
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
        final notExpired = !DateTime(
          expiry.year,
          expiry.month,
          expiry.day,
        ).isBefore(
          DateTime(today.year, today.month, today.day),
        );

        return batch.quantityStrips > 0 && notExpired;
      }).toList();
    } catch (_) {
      _errorMessage = 'Could not load available batches.';
    }

    _isLoading = false;
    notifyListeners();
  }
  void resetSaleForm() {
    _cart.clear();
    _selectedMedicine = null;
    _selectedBatch = null;
    _batches = [];
    _errorMessage = null;
    notifyListeners();
  }

  void selectBatch(int? batchId) {
    _selectedBatch = _batches
        .where((batch) => batch.id == batchId)
        .firstOrNull;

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

  bool addToCart(String quantityText) {
    final quantity = int.tryParse(quantityText.trim());
    if (_selectedMedicine == null ||
        _selectedBatch == null ||
        quantity == null ||
        quantity <= 0) {
      _errorMessage = 'Select a medicine, batch and valid quantity.';
      notifyListeners();
      return false;
    }

    if (quantity > _selectedBatch!.quantityStrips) {
      _errorMessage = 'Insufficient stock for this batch.';
      notifyListeners();
      return false;
    }

    // Prevent adding the same batch twice.
    final existingIndex = _cart.indexWhere(
          (item) => item.batch.id == _selectedBatch!.id,
    );

    final alreadyAdded = existingIndex == -1
        ? 0
        : _cart[existingIndex].quantity;

    if (alreadyAdded + quantity > _selectedBatch!.quantityStrips) {
      _errorMessage = 'Cart quantity exceeds available stock.';
      notifyListeners();
      return false;
    }

    if (existingIndex >= 0) {
      final existing = _cart[existingIndex];

      _cart[existingIndex] = CartItem(
        medicine: existing.medicine,
        batch: existing.batch,
        quantity: existing.quantity + quantity,
      );
    } else {
      _cart.add(
        CartItem(
          medicine: _selectedMedicine!,
          batch: _selectedBatch!,
          quantity: quantity,
        ),
      );
    }
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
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
      // Reuse an existing patient only when phone, name and age match.
      final matchingPatients =
      await _patientRepository.getPatientsByPhone(phone.trim());

      Patient? patient;

      for (final existing in matchingPatients) {
        if (existing.name.trim().toLowerCase() ==
            name.trim().toLowerCase() &&
            existing.age == parsedAge) {
          patient = existing;
          break;
        }
      }

      // Otherwise create a new patient.
      patient ??= Patient(
        name: name.trim(),
        age: parsedAge,
        phone: phone.trim(),
        address: address.trim().isEmpty ? null : address.trim(),
      );

      final patientId = patient.id ??
          await _patientRepository.addPatient(patient);

      final saleId = await _salesRepository.completeSale(
        patientId: patientId,
        items: _cart.map((item) {
          return SaleItemRequest(
            batchId: item.batch.id!,
            quantityStrips: item.quantity,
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
