
import 'package:sqflite/sqflite.dart';

import '../../models/medicine_batch.dart';

abstract class BatchRepository {
  Future<List<MedicineBatch>> getBatches(int medicineId);

  Future<int> receiveStock(MedicineBatch batch);

  Future<int> getTotalQuantity(int medicineId);
}

class SqliteBatchRepository implements BatchRepository {
  SqliteBatchRepository(this._db);

  final Database _db;

  @override
  Future<List<MedicineBatch>> getBatches(int medicineId) async {
    final rows = await _db.query(
      'batches',
      where: 'medicine_id = ?',
      whereArgs: [medicineId],
      orderBy: 'expiry_date ASC',
    );

    return rows.map(MedicineBatch.fromMap).toList();
  }

  @override
  Future<int> receiveStock(MedicineBatch batch) async {
    if (batch.quantityStrips <= 0) {
      throw ArgumentError('Quantity must be greater than zero.');
    }

    return _db.transaction((txn) async {
      final date = batch.expiryDate.toIso8601String().split('T').first;

      final existing = await txn.query(
        'batches',
        where: '''
          medicine_id = ?
          AND batch_no = ?
          AND expiry_date = ?
        ''',
        whereArgs: [
          batch.medicineId,
          batch.batchNumber.trim(),
          date,
        ],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final existingId = existing.first['id'] as int;
        final currentQuantity = existing.first['qty_strips'] as int;

        await txn.update(
          'batches',
          {
            'qty_strips': currentQuantity + batch.quantityStrips,
            'buy_price_paise': batch.buyPricePaise,
            'sell_price_paise': batch.sellPricePaise,
          },
          where: 'id = ?',
          whereArgs: [existingId],
        );

        return existingId;
      }

      return txn.insert('batches', batch.toMap());
    });
  }

  @override
  Future<int> getTotalQuantity(int medicineId) async {
    final result = await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(qty_strips), 0) AS total
      FROM batches
      WHERE medicine_id = ?
      ''',
      [medicineId],
    );

    return result.first['total'] as int;
  }
}
