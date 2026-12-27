
import 'package:sqflite/sqflite.dart';

import '../../models/dashboard_summary.dart';

abstract class DashboardRepository {
  Future<DashboardSummary> getDashboardSummary();
  Future<Map<String, int>> getSalesByDate({
    required DateTime start,
    required DateTime end,
  });
  Future<Map<String, int>> getPurchasesByDate({
    required DateTime start,
    required DateTime end,
  });
}

class SqliteDashboardRepository implements DashboardRepository {
  SqliteDashboardRepository(this._db);

  final Database _db;

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    final now = DateTime.now();
    final today = _dateString(now);
    final tomorrow = _dateString(
      DateTime(now.year, now.month, now.day + 1),
    );
    final expiryLimit = _dateString(
      DateTime(now.year, now.month, now.day + 30),
    );


    final salesRows = await _db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_paise), 0) AS total,
        COUNT(*) AS bill_count
      FROM sales
      WHERE date_time >= ? AND date_time < ?
      ''',
      [today, tomorrow],
    );

    final medicineRows = await _db.rawQuery(
      'SELECT COUNT(*) AS total FROM medicines',
    );

    final stockRows = await _db.rawQuery(
      'SELECT COALESCE(SUM(qty_strips), 0) AS total FROM batches',
    );

    final lowStockRows = await _db.rawQuery(
      '''
      SELECT
        m.id,
        m.name,
        m.company,
        m.low_stock_level,
        COALESCE(SUM(b.qty_strips), 0) AS quantity
      FROM medicines m
      LEFT JOIN batches b ON b.medicine_id = m.id
      GROUP BY m.id
      HAVING quantity <= m.low_stock_level
      ORDER BY quantity ASC, m.name ASC
      ''',
    );

    final expiringBatches = await _getExpiryBatches(
      today,
      expiryLimit,
      expired: false,
    );

    final expiredBatches = await _getExpiryBatches(
      today,
      expiryLimit,
      expired: true,
    );

    final salesRow = salesRows.first;
    final medicineRow = medicineRows.first;
    final stockRow = stockRows.first;

    return DashboardSummary(
      todaySalesPaise: _intValue(salesRow['total']),
      todayBillCount: _intValue(salesRow['bill_count']),
      totalMedicineCount: _intValue(medicineRow['total']),
      totalStockStrips: _intValue(stockRow['total']),
      lowStockMedicines: lowStockRows.map((row) {
        return MedicineStockAlert(
          medicineId: _intValue(row['id']),
          name: row['name'] as String,
          company: row['company'] as String,
          quantity: _intValue(row['quantity']),
          lowStockLevel: _intValue(row['low_stock_level']),
        );
      }).toList(),
      expiringBatches: expiringBatches,
      expiredBatches: expiredBatches,
    );
  }

  @override
  Future<Map<String, int>> getPurchasesByDate({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await _db.rawQuery(
      '''
    SELECT
      DATE(date_time) AS purchase_date,
      COALESCE(
        SUM(qty_change * unit_cost_paise),
        0
      ) AS total
    FROM stock_movements
    WHERE type = 'purchase'
      AND date_time >= ?
      AND date_time < ?
      AND unit_cost_paise IS NOT NULL
    GROUP BY DATE(date_time)
    ORDER BY purchase_date ASC
    ''',
      [
        start.toIso8601String(),
        end.toIso8601String(),
      ],
    );

    return {
      for (final row in rows)
        row['purchase_date'] as String:
        (row['total'] as num).toInt(),
    };
  }

  @override
  Future<Map<String, int>> getSalesByDate({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await _db.rawQuery(
      '''
    SELECT
      DATE(date_time) AS sale_date,
      COALESCE(SUM(total_paise), 0) AS total
    FROM sales
    WHERE date_time >= ? AND date_time < ?
    GROUP BY DATE(date_time)
    ORDER BY sale_date ASC
    ''',
      [
        start.toIso8601String(),
        end.toIso8601String(),
      ],
    );

    return {
      for (final row in rows)
        row['sale_date'] as String: (row['total'] as num).toInt(),
    };
  }


  Future<List<ExpiryBatchAlert>> _getExpiryBatches(
      String today,
      String expiryLimit, {
        required bool expired,
      }) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        b.id AS batch_id,
        b.batch_no,
        b.expiry_date,
        b.qty_strips,
        m.name AS medicine_name,
        m.company
      FROM batches b
      INNER JOIN medicines m ON m.id = b.medicine_id
      WHERE b.qty_strips > 0
        AND ${expired
          ? 'b.expiry_date < ?'
          : 'b.expiry_date >= ? AND b.expiry_date <= ?'}
      ORDER BY b.expiry_date ASC
      ''',
      expired ? [today] : [today, expiryLimit],
    );

    return rows.map((row) {
      return ExpiryBatchAlert(
        batchId: _intValue(row['batch_id']),
        medicineName: row['medicine_name'] as String,
        company: row['company'] as String,
        batchNumber: row['batch_no'] as String,
        expiryDate: DateTime.parse(row['expiry_date'] as String),
        quantity: _intValue(row['qty_strips']),
      );
    }).toList();
  }

  String _dateString(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  int _intValue(Object? value) => (value as num?)?.toInt() ?? 0;
}
