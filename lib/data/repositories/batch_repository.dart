import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../models/medicine_batch.dart';

class DuplicateMedicineBatchException implements Exception {
  DuplicateMedicineBatchException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class BatchRepository {
  Future<List<MedicineBatch>> getBatches(int medicineId);

  Future<List<Map<String, Object?>>> getInventoryRows({
    String query = '',
  });

  Future<int> receiveStock(MedicineBatch batch);

  Future<int> getTotalQuantity(int medicineId);
}

class SqliteBatchRepository implements BatchRepository {
  SqliteBatchRepository(this._db);

  final Database _db;
  final Random _random = Random.secure();

  @override
  Future<List<MedicineBatch>> getBatches(int medicineId) async {
    final rows = await _db.query(
      'medicine_items',
      where: 'med_id = ?',
      whereArgs: [medicineId],
      orderBy: 'expiry_date ASC',
    );

    return rows.map(MedicineBatch.fromMap).toList();
  }


  @override
  Future<List<Map<String, Object?>>> getInventoryRows({
    String query = '',
  }) async {
    final term = query.trim();

    final batchRows = await _db.rawQuery(
      '''
    SELECT
      mi.id AS batch_record_id,
      mi.batch_id,
      mi.purchased_date,
      mi.expiry_date,
      mi.med_id AS medicine_id,
      mi.med_name AS medicine_name,
      mi.purchased_quantity,
      mi.available_quantity,
      mi.strip_ids,
      mi.buy_price_paise,
      mi.sell_price_paise,
      m.company,
      m.category,
      m.medicine_type,
      m.total_quantity AS total_medicine_quantity
    FROM medicine_items mi
    INNER JOIN medicines m ON m.id = mi.med_id
    WHERE
      ? = ''
      OR m.name LIKE ?
      OR m.company LIKE ?
      OR m.category LIKE ?
      OR m.medicine_type LIKE ?
      OR mi.batch_id LIKE ?
      OR CAST(mi.med_id AS TEXT) LIKE ?
      OR mi.purchased_date LIKE ?
      OR mi.expiry_date LIKE ?
    ORDER BY
      m.name COLLATE NOCASE,
      mi.expiry_date ASC,
      mi.id ASC
    ''',
      [
        term,
        '%$term%',
        '%$term%',
        '%$term%',
        '%$term%',
        '%$term%',
        '%$term%',
        '%$term%',
        '%$term%',
      ],
    );

    // Group batch records by medicine ID.
    final Map<int, Map<String, Object?>> grouped = {};

    for (final batch in batchRows) {
      final medicineId = (batch['medicine_id'] as num).toInt();

      grouped.putIfAbsent(medicineId, () {
        return {
          'medicine_id': medicineId,
          'medicine_name': batch['medicine_name'],
          'company': batch['company'],
          'category': batch['category'],
          'medicine_type': batch['medicine_type'],
          'total_medicine_quantity':
          (batch['total_medicine_quantity'] as num?)?.toInt() ?? 0,
          'quantity':
          (batch['total_medicine_quantity'] as num?)?.toInt() ?? 0,
          'batches': <Map<String, Object?>>[],
        };
      });

      final batches =
      grouped[medicineId]!['batches'] as List<Map<String, Object?>>;

      batches.add({
        'batch_record_id': batch['batch_record_id'],
        'batch_id': batch['batch_id'],
        'purchased_date': batch['purchased_date'],
        'expiry_date': batch['expiry_date'],
        'purchased_quantity': batch['purchased_quantity'],
        'available_quantity': batch['available_quantity'],
        'strip_ids': batch['strip_ids'],
        'buy_price_paise': batch['buy_price_paise'],
        'sell_price_paise': batch['sell_price_paise'],
      });
    }

    // Convert the batch list into JSON for the table cell.
    return grouped.values.map((medicine) {
      final batches = medicine['batches']
      as List<Map<String, Object?>>;

      return {
        ...medicine,
        'batches_json': jsonEncode(batches),
      };
    }).toList();
  }

  @override
  Future<int> receiveStock(MedicineBatch batch) async {
    final batchNumber = batch.batchNumber.trim();

    if (batchNumber.isEmpty) {
      throw ArgumentError('Batch ID is required.');
    }

    if (batch.quantityStrips <= 0) {
      throw ArgumentError('Quantity must be greater than zero.');
    }

    if (batch.buyPricePaise < 0 || batch.sellPricePaise < 0) {
      throw ArgumentError('Prices cannot be negative.');
    }

    final now = DateTime.now();
    final purchasedDate = (batch.purchasedDate ?? now)
        .toIso8601String()
        .split('T')
        .first;
    final expiryDate =
        batch.expiryDate.toIso8601String().split('T').first;

    if (!batch.expiryDate.isAfter(now)) {
      throw ArgumentError('Expiry date must be in the future.');
    }

    return _db.transaction((txn) async {
      final medicineRows = await txn.query(
        'medicines',
        columns: ['id', 'name'],
        where: 'id = ?',
        whereArgs: [batch.medicineId],
        limit: 1,
      );

      if (medicineRows.isEmpty) {
        throw ArgumentError('Selected medicine was not found.');
      }

      final medicineName = medicineRows.first['name'] as String;

      final existing = await txn.query(
        'medicine_items',
        columns: ['id'],
        where: 'med_id = ? AND batch_id = ?',
        whereArgs: [batch.medicineId, batchNumber],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        throw DuplicateMedicineBatchException(
          'This batch ID is already registered for this medicine.',
        );
      }

      final timestamp = now.microsecondsSinceEpoch;

      final stripIds = List<String>.generate(
        batch.quantityStrips,
            (index) =>
        'STR-${batch.medicineId}-$timestamp-${_random.nextInt(1 << 32)}-$index',
      );

      final batchId = await txn.insert(
        'medicine_items',
        {
          'med_id': batch.medicineId,
          'med_name': medicineName,
          'batch_id': batchNumber,
          'purchased_date': purchasedDate,
          'expiry_date': expiryDate,
          'purchased_quantity': batch.quantityStrips,
          'available_quantity': batch.quantityStrips,
          'strip_ids': jsonEncode(stripIds),
          'buy_price_paise': batch.buyPricePaise,
          'sell_price_paise': batch.sellPricePaise,
        },
      );

      await txn.rawUpdate(
        '''
        UPDATE medicines
        SET total_quantity = total_quantity + ?
        WHERE id = ?
        ''',
        [batch.quantityStrips, batch.medicineId],
      );

      return batchId;
    });
  }

  @override
  Future<int> getTotalQuantity(int medicineId) async {
    final result = await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(available_quantity), 0) AS total
      FROM medicine_items
      WHERE med_id = ?
      ''',
      [medicineId],
    );

    return (result.first['total'] as num).toInt();
  }
}