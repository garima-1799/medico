
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

class MedicineCatalog {
  static Future<void> seed(Database db) async {
    // Read the medicine catalogue from JSON assets.
    final jsonString = await rootBundle.loadString(
      'assets/medico_medicine_list.json',
    );

    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final medicines = decoded['medicines'] as List<dynamic>;

    await db.transaction((txn) async {
      for (final item in medicines) {
        final medicine = item as Map<String, dynamic>;

        final name = medicine['name'] as String;
        final company = medicine['company'] as String;
        final category = (medicine['category'] as String).toLowerCase();

        // JSON prices are in rupees. SQLite stores integer paise.
        final purchasePricePaise =
        ((medicine['purchase_price'] as num) * 100).round();

        final sellingPricePaise =
        ((medicine['selling_price'] as num) * 100).round();

        final values = {
          'name': name,
          'company': company,
          'category': category,
          'medicine_type': category,
          'purchase_price_paise': purchasePricePaise,
          'selling_price_paise': sellingPricePaise,
          'low_stock_level':
          (medicine['low_stock_level'] as num?)?.toInt() ?? 30,
        };

        // Find existing medicine using its unique name + company.
        final existing = await txn.query(
          'medicines',
          columns: ['id'],
          where: 'name = ? AND company = ?',
          whereArgs: [name, company],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          // Update catalogue fields without changing the medicine ID.
          await txn.update(
            'medicines',
            values,
            where: 'id = ?',
            whereArgs: [existing.first['id']],
          );
        } else {
          await txn.insert('medicines', values);
        }
      }
    });
  }
}
