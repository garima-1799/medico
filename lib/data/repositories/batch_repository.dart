import 'package:sqflite/sqflite.dart';
import '../../models/medicine_batch.dart';

abstract class BatchRepository {
  Future<List<MedicineBatch>> getBatches(int medicineId);
  Future<List<Map<String, Object?>>> getInventoryRows({String query = ''});
  Future<int> receiveStock(MedicineBatch batch);
  Future<int> getTotalQuantity(int medicineId);
}

class SqliteBatchRepository implements BatchRepository {
  SqliteBatchRepository(this._db);
  final Database _db;

  @override
  Future<List<MedicineBatch>> getBatches(int medicineId) async {
    final rows = await _db.query(
      'batches', where: 'medicine_id = ?', whereArgs: [medicineId],
      orderBy: 'expiry_date ASC',
    );
    return rows.map(MedicineBatch.fromMap).toList();
  }

  @override
  Future<List<Map<String, Object?>>> getInventoryRows({
    String query = '',
  }) async {
    final term = query.trim();

    if (term.isEmpty) {
      return _fetchInventoryRows('', []);
    }

    final conditions = <String>[];
    final args = <Object?>[];

    // 1. Text search: medicine, company, category, type and batch ID.
    conditions.add('''
    (
      m.name LIKE ? OR
      m.company LIKE ? OR
      m.category LIKE ? OR
      m.medicine_type LIKE ? OR
      b.batch_no LIKE ? OR
      CAST(b.id AS TEXT) LIKE ?
    )
  ''');

    args.addAll(List.filled(6, '%$term%'));

    // 2. Expiry search: 30 days, 60 days, etc.
    final daysMatch = RegExp(
      r'^(\d+)\s*days?$',
      caseSensitive: false,
    ).firstMatch(term);

    if (daysMatch != null) {
      final days = int.parse(daysMatch.group(1)!);

      conditions.add('''
      (
        date(b.expiry_date) >= date('now','localtime')
        AND date(b.expiry_date) <=
            date('now','localtime', ?)
      )
    ''');

      args.add('+$days days');
    }

    // 3. Date search: yyyy-MM-dd or dd/MM/yyyy.
    DateTime? parsedDate = DateTime.tryParse(term);

    if (parsedDate == null) {
      final parts = term.split('/');

      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);

        if (day != null && month != null && year != null) {
          try {
            final candidate = DateTime(year, month, day);

            if (candidate.day == day &&
                candidate.month == month &&
                candidate.year == year) {
              parsedDate = candidate;
            }
          } catch (_) {}
        }
      }
    }

    if (parsedDate != null) {
      final date = parsedDate.toIso8601String().split('T').first;

      conditions.add('''
      (
        date(b.purchased_date) = date(?)
        OR date(b.expiry_date) = date(?)
      )
    ''');

      args.addAll([date, date]);
    }

    // 4. Price search: 50, 50.00 or ₹50.
    final priceText = term
        .replaceAll(RegExp(r'₹|rs\.?', caseSensitive: false), '')
        .replaceAll(',', '')
        .trim();

    final price = double.tryParse(priceText);

    if (price != null && daysMatch == null) {
      final pricePaise = (price * 100).round();

      conditions.add('''
      (
        b.buy_price_paise = ?
        OR b.sell_price_paise = ?
      )
    ''');

      args.addAll([pricePaise, pricePaise]);
    }

    return _fetchInventoryRows(
      conditions.join(' OR '),
      args,
    );
  }

  Future<List<Map<String, Object?>>> _fetchInventoryRows(
    String where,
    List<Object?> args,
  ) async {
    return _db.rawQuery('''
    SELECT
      b.id AS batch_record_id,
      b.batch_no AS batch_id,
      b.purchased_date,
      b.medicine_id,
      m.name AS medicine_name,
      m.company,
      m.category,
      m.medicine_type,
      m.low_stock_level,
      b.sell_price_paise,
      b.buy_price_paise,
      b.qty_strips AS quantity,
      b.expiry_date,
      (
        SELECT COALESCE(SUM(b2.qty_strips), 0)
        FROM batches b2
        WHERE b2.medicine_id = m.id
      ) AS total_medicine_quantity
    FROM batches b
    INNER JOIN medicines m ON m.id = b.medicine_id
    ${where.isEmpty ? '' : 'WHERE ($where)'}
    ORDER BY m.name COLLATE NOCASE,
             b.purchased_date DESC,
             b.id DESC
  ''', args);
  }

  @override
  Future<int> receiveStock(MedicineBatch batch) async {
    if (batch.quantityStrips <= 0)
      throw ArgumentError('Quantity must be greater than zero.');
    if (batch.buyPricePaise < 0 || batch.sellPricePaise < 0)
      throw ArgumentError('Prices cannot be negative.');

    return _db.transaction((txn) async {
      final date = batch.expiryDate.toIso8601String().split('T').first;
      final purchasedDate = (batch.purchasedDate ?? DateTime.now())
          .toIso8601String()
          .split('T')
          .first;
      final existing = await txn.query('batches',
          where: 'medicine_id = ? AND batch_no = ? AND expiry_date = ?',
          whereArgs: [batch.medicineId, batch.batchNumber.trim(), date],
          limit: 1);

      late int batchId;
      if (existing.isNotEmpty) {
        batchId = (existing.first['id'] as num).toInt();
        final current = (existing.first['qty_strips'] as num).toInt();
        await txn.update(
            'batches',
            {
              'qty_strips': current + batch.quantityStrips,
              'buy_price_paise': batch.buyPricePaise,
              'sell_price_paise': batch.sellPricePaise,
            },
            where: 'id = ?',
            whereArgs: [batchId]);
      } else {
        batchId = await txn.insert('batches', {
          ...batch.toMap(),
          'purchased_date': purchasedDate,
        });
      }

      await txn.insert('stock_movements', {
        'batch_id': batchId,
        'type': 'purchase',
        'qty_change': batch.quantityStrips,
        'date_time': DateTime.now().toIso8601String(),
        'note': 'Stock received - Batch ${batch.batchNumber}',
        'unit_cost_paise': batch.buyPricePaise,
      });
      return batchId;
    });
  }

  @override
  Future<int> getTotalQuantity(int medicineId) async {
    final result = await _db.rawQuery(
        'SELECT COALESCE(SUM(qty_strips), 0) AS total FROM batches WHERE medicine_id = ?',
        [medicineId]);
    return (result.first['total'] as num).toInt();
  }
}
