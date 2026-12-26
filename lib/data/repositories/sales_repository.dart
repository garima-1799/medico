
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
    required int patientId,
    required List<SaleItemRequest> items,
  });

  Future<List<SaleHistory>> getSalesHistory();

  Future<SaleHistory?> getSaleDetails(int saleId);
}

class SqliteSalesRepository implements SalesRepository {
  SqliteSalesRepository(this._db);

  final Database _db;
  @override
  Future<List<SaleHistory>> getSalesHistory() async {
    final rows = await _fetchSaleRows();

    return _mapSaleRows(rows);
  }

  @override
  Future<SaleHistory?> getSaleDetails(int saleId) async {
    final rows = await _fetchSaleRows(saleId: saleId);

    final sales = _mapSaleRows(rows);

    if (sales.isEmpty) return null;

    return sales.first;
  }

  Future<List<Map<String, Object?>>> _fetchSaleRows({
    int? saleId,
  }) async {
    return _db.rawQuery(
      '''
    SELECT
      s.id AS sale_id,
      s.date_time,
      s.total_paise,

      p.id AS patient_id,
      p.name AS patient_name,
      p.age AS patient_age,
      p.phone AS patient_phone,
      p.address AS patient_address,

      si.id AS sale_item_id,
      si.batch_id,
      si.qty_strips,
      si.unit_price_paise,

      b.batch_no,
      m.name AS medicine_name,
      m.company AS medicine_company

    FROM sales s

    INNER JOIN patients p
      ON p.id = s.patient_id

    INNER JOIN sale_items si
      ON si.sale_id = s.id

    INNER JOIN batches b
      ON b.id = si.batch_id

    INNER JOIN medicines m
      ON m.id = b.medicine_id

    ${saleId != null ? 'WHERE s.id = ?' : ''}

    ORDER BY s.date_time DESC, si.id ASC
    ''',
      saleId != null ? [saleId] : [],
    );
  }

  List<SaleHistory> _mapSaleRows(
      List<Map<String, Object?>> rows,
      ) {
    final grouped = <int, List<Map<String, Object?>>>{};

    for (final row in rows) {
      final saleId = row['sale_id'] as int;

      grouped.putIfAbsent(saleId, () => []);
      grouped[saleId]!.add(row);
    }

    return grouped.entries.map((entry) {
      final saleRows = entry.value;
      final first = saleRows.first;

      final items = saleRows.map((row) {
        return SaleHistoryItem(
          saleItemId: row['sale_item_id'] as int,
          batchId: row['batch_id'] as int,
          batchNumber: row['batch_no'] as String,
          medicineName: row['medicine_name'] as String,
          company: row['medicine_company'] as String,
          quantityStrips: row['qty_strips'] as int,
          unitPricePaise: row['unit_price_paise'] as int,
        );
      }).toList();

      return SaleHistory(
        id: first['sale_id'] as int,
        dateTime: DateTime.parse(first['date_time'] as String),
        totalPaise: first['total_paise'] as int,
        patientId: first['patient_id'] as int,
        patientName: first['patient_name'] as String,
        patientAge: first['patient_age'] as int,
        patientPhone: first['patient_phone'] as String,
        patientAddress: first['patient_address'] as String?,
        items: items,
      );
    }).toList();
  }
  @override
  Future<int> completeSale({
    required int patientId,
    required List<SaleItemRequest> items,
  }) async {
    if (items.isEmpty) {
      throw SaleValidationException(
        'Please select at least one medicine.',
      );
    }

    for (final item in items) {
      if (item.quantityStrips <= 0) {
        throw SaleValidationException(
          'Quantity must be greater than zero.',
        );
      }
    }

    return _db.transaction((txn) async {
      // Confirm that the patient exists.
      final patientRows = await txn.query(
        'patients',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [patientId],
        limit: 1,
      );

      if (patientRows.isEmpty) {
        throw SaleValidationException(
          'Patient not found.',
        );
      }

      // Fetch batch prices and calculate the total.
      var totalPaise = 0;

      for (final item in items) {
        final batchRows = await txn.query(
          'batches',
          columns: [
            'id',
            'qty_strips',
            'sell_price_paise',
          ],
          where: 'id = ?',
          whereArgs: [item.batchId],
          limit: 1,
        );

        if (batchRows.isEmpty) {
          throw SaleValidationException(
            'Selected medicine batch was not found.',
          );
        }

        final batch = batchRows.first;
        final availableQuantity = batch['qty_strips'] as int;
        final unitPrice = batch['sell_price_paise'] as int;

        if (availableQuantity < item.quantityStrips) {
          throw InsufficientStockException(
            'Insufficient stock. Available: $availableQuantity strips.',
          );
        }

        totalPaise += unitPrice * item.quantityStrips;
      }

      final now = DateTime.now().toIso8601String();

      // Create the sale record.
      final saleId = await txn.insert(
        'sales',
        {
          'patient_id': patientId,
          'date_time': now,
          'total_paise': totalPaise,
        },
      );

      // Save each item and deduct its batch quantity.
      for (final item in items) {
        final batchRows = await txn.query(
          'batches',
          columns: ['sell_price_paise'],
          where: 'id = ?',
          whereArgs: [item.batchId],
          limit: 1,
        );

        final unitPrice =
        batchRows.first['sell_price_paise'] as int;

        final updatedRows = await txn.rawUpdate(
          '''
          UPDATE batches
          SET qty_strips = qty_strips - ?
          WHERE id = ?
          AND qty_strips >= ?
          ''',
          [
            item.quantityStrips,
            item.batchId,
            item.quantityStrips,
          ],
        );

        if (updatedRows != 1) {
          throw InsufficientStockException(
            'Stock changed or is insufficient. Please try again.',
          );
        }

        // Save the sale item with a price snapshot.
        await txn.insert(
          'sale_items',
          {
            'sale_id': saleId,
            'batch_id': item.batchId,
            'qty_strips': item.quantityStrips,
            'unit_price_paise': unitPrice,
          },
        );

        // Record the stock deduction.
        await txn.insert(
          'stock_movements',
          {
            'batch_id': item.batchId,
            'type': 'sale',
            'qty_change': -item.quantityStrips,
            'date_time': now,
            'note': 'Sale #$saleId',
          },
        );
      }

      return saleId;
    });
  }
}
