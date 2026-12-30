import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../models/sale_history.dart';
import '../../models/sale_item.dart';

class InsufficientStockException implements Exception {
  InsufficientStockException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SaleValidationException implements Exception {
  SaleValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class SalesRepository {
  Future<int> completeSale({
    required String patientName,
    required int age,
    required String phone,
    required String address,
    required List<SaleItemRequest> items,
  });

  Future<List<SaleHistory>> getSalesHistory();

  Future<SaleHistory?> getSaleDetails(int saleId);
}

class SqliteSalesRepository implements SalesRepository {
  SqliteSalesRepository(this._db);

  final Database _db;

  @override
  Future<int> completeSale({
    required String patientName,
    required int age,
    required String phone,
    required String address,
    required List<SaleItemRequest> items,
  }) async {
    if (patientName.trim().isEmpty) {
      throw SaleValidationException('Patient name is required.');
    }

    if (age <= 0 || age > 120) {
      throw SaleValidationException('Enter a valid patient age.');
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(phone.trim())) {
      throw SaleValidationException('Enter a valid 10-digit phone number.');
    }

    if (items.isEmpty) {
      throw SaleValidationException('Add at least one medicine.');
    }

    return _db.transaction((txn) async {
      final saleLines = <Map<String, Object?>>[];
      var totalPaise = 0;

      // Validate every line and prepare its exact strip IDs.
      for (final item in items) {
        if (item.quantity <= 0) {
          throw SaleValidationException(
            'Medicine quantity must be greater than zero.',
          );
        }

        final rows = await txn.query(
          'medicine_items',
          columns: [
            'id',
            'med_id',
            'med_name',
            'batch_id',
            'available_quantity',
            'strip_ids',
            'sell_price_paise',
          ],
          where: 'med_id = ? AND batch_id = ?',
          whereArgs: [item.medicineId, item.batchId],
          limit: 1,
        );

        if (rows.isEmpty) {
          throw SaleValidationException(
            'Batch ${item.batchId} was not found.',
          );
        }

        final batch = rows.first;
        final available = (batch['available_quantity'] as num).toInt();

        final decoded = jsonDecode(
          (batch['strip_ids'] as String?) ?? '[]',
        );

        final availableStripIds = List<String>.from(decoded as List);

        if (available < item.quantity ||
            availableStripIds.length < item.quantity) {
          throw InsufficientStockException(
            'Insufficient stock for ${item.medicineName}.',
          );
        }

        // Check the selected IDs still belong to this batch.
        if (item.stripIds.length != item.quantity ||
            item.stripIds.toSet().length != item.stripIds.length ||
            !availableStripIds.toSet().containsAll(item.stripIds)) {
          throw InsufficientStockException(
            'Some selected strips are no longer available. Refresh stock and try again.',
          );
        }

        final unitPrice =
        (batch['sell_price_paise'] as num).toInt();

        totalPaise += unitPrice * item.quantity;

        saleLines.add({
          'med_id': item.medicineId,
          'med_name': batch['med_name'] as String,
          'batch_id': item.batchId,
          'quantity': item.quantity,
          'unit_price_paise': unitPrice,
          'strip_ids': item.stripIds,
        });
      }

      // Insert one sale row containing all medicine lines.
      final saleId = await txn.insert('sales', {
        'patient_name': patientName.trim(),
        'age': age,
        'phone': phone.trim(),
        'address': address.trim(),
        'sale_date': DateTime.now().toIso8601String(),
        'medicines_json': jsonEncode(saleLines),
        'total_amount_paise': totalPaise,
      });

      // Deduct each line's selected strips from its batch.
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final line = saleLines[i];

        final rows = await txn.query(
          'medicine_items',
          columns: ['strip_ids', 'available_quantity'],
          where: 'med_id = ? AND batch_id = ?',
          whereArgs: [item.medicineId, item.batchId],
          limit: 1,
        );

        final currentIds = List<String>.from(
          jsonDecode(rows.first['strip_ids'] as String) as List,
        );

        final remainingIds = currentIds
            .where((id) => !item.stripIds.contains(id))
            .toList();

        if (remainingIds.length !=
            currentIds.length - item.quantity) {
          throw InsufficientStockException(
            'Stock changed while completing the sale.',
          );
        }

        final updated = await txn.update(
          'medicine_items',
          {
            'strip_ids': jsonEncode(remainingIds),
            'available_quantity': remainingIds.length,
          },
          where: 'med_id = ? AND batch_id = ? AND available_quantity >= ?',
          whereArgs: [
            item.medicineId,
            item.batchId,
            item.quantity,
          ],
        );

        if (updated != 1) {
          throw InsufficientStockException(
            'Could not update stock for ${item.medicineName}.',
          );
        }

        final medicineUpdated = await txn.rawUpdate(
          '''
  UPDATE medicines
  SET total_quantity = total_quantity - ?
  WHERE id = ? AND total_quantity >= ?
  ''',
          [item.quantity, item.medicineId, item.quantity],
        );

        if (medicineUpdated != 1) {
          throw InsufficientStockException(
            'Medicine stock total is inconsistent. Sale cancelled.',
          );
        }
      }

      return saleId;
    });
  }

  @override
  Future<List<SaleHistory>> getSalesHistory() async {
    final rows = await _db.query(
      'sales',
      orderBy: 'sale_date DESC',
    );

    return rows.map(_mapSale).toList();
  }

  @override
  Future<SaleHistory?> getSaleDetails(int saleId) async {
    final rows = await _db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [saleId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return _mapSale(rows.first);
  }

  SaleHistory _mapSale(Map<String, Object?> row) {
    final decoded = jsonDecode(
      (row['medicines_json'] as String?) ?? '[]',
    ) as List;

    final items = decoded.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);

      return SaleHistoryItem(
        medicineId: (item['med_id'] as num).toInt(),
        medicineName: item['med_name'] as String,
        batchId: item['batch_id'] as String,
        quantity: (item['quantity'] as num).toInt(),
        unitPricePaise:
        (item['unit_price_paise'] as num).toInt(),
        stripIds: List<String>.from(item['strip_ids'] as List),
      );
    }).toList();

    return SaleHistory(
      id: (row['id'] as num).toInt(),
      dateTime: DateTime.parse(row['sale_date'] as String),
      totalPaise: (row['total_amount_paise'] as num).toInt(),
      patientName: row['patient_name'] as String,
      patientAge: (row['age'] as num).toInt(),
      patientPhone: row['phone'] as String,
      patientAddress: row['address'] as String?,
      items: items,
    );
  }
}