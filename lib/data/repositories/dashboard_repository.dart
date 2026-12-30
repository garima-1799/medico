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
        COALESCE(SUM(total_amount_paise), 0) AS total,
        COUNT(*) AS bill_count
      FROM sales
      WHERE sale_date >= ? AND sale_date < ?
      ''',
      [today, tomorrow],
    );

    final medicineRows = await _db.rawQuery(
      'SELECT COUNT(*) AS total FROM medicines',
    );

    final stockRows = await _db.rawQuery(
      'SELECT COALESCE(SUM(available_quantity), 0) AS total '
          'FROM medicine_items',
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

    return DashboardSummary(
      todaySalesPaise: _intValue(salesRows.first['total']),
      todayBillCount: _intValue(salesRows.first['bill_count']),
      totalMedicineCount: _intValue(medicineRows.first['total']),
      totalStockStrips: _intValue(stockRows.first['total']),
      expiringBatches: expiringBatches,
      expiredBatches: expiredBatches,
    );
  }

  @override
  Future<Map<String, int>> getSalesByDate({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        DATE(sale_date) AS sale_date,
        COALESCE(SUM(total_amount_paise), 0) AS total
      FROM sales
      WHERE sale_date >= ? AND sale_date < ?
      GROUP BY DATE(sale_date)
      ORDER BY sale_date
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return {
      for (final row in rows)
        row['sale_date'] as String: _intValue(row['total']),
    };
  }

  @override
  Future<Map<String, int>> getPurchasesByDate({
    required DateTime start,
    required DateTime end,
  }) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        DATE(purchased_date) AS purchase_date,
        COALESCE(
          SUM(purchased_quantity * buy_price_paise),
          0
        ) AS total
      FROM medicine_items
      WHERE purchased_date >= ?
        AND purchased_date < ?
      GROUP BY DATE(purchased_date)
      ORDER BY purchase_date
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return {
      for (final row in rows)
        row['purchase_date'] as String: _intValue(row['total']),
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
        mi.id AS batch_record_id,
        mi.batch_id,
        mi.expiry_date,
        mi.available_quantity,
        m.name AS medicine_name,
        m.company
      FROM medicine_items mi
      INNER JOIN medicines m ON m.id = mi.med_id
      WHERE mi.available_quantity > 0
        AND ${
          expired
              ? 'mi.expiry_date < ?'
              : 'mi.expiry_date >= ? AND mi.expiry_date <= ?'
      }
      ORDER BY mi.expiry_date ASC
      ''',
      expired ? [today] : [today, expiryLimit],
    );

    return rows.map((row) {
      return ExpiryBatchAlert(
        batchId: _intValue(row['batch_record_id']),
        medicineName: row['medicine_name'] as String,
        company: row['company'] as String,
        batchNumber: row['batch_id'] as String,
        expiryDate: DateTime.parse(row['expiry_date'] as String),
        quantity: _intValue(row['available_quantity']),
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