import 'package:sqflite/sqflite.dart';

import '../../models/medicine.dart';

class DuplicateMedicineException implements Exception {}

abstract class MedicineRepository {
  Future<List<Medicine>> getAll({String query = ''});

  Future<int> add(Medicine medicine);
}

class SqliteMedicineRepository implements MedicineRepository {
  SqliteMedicineRepository(this._db);

  final Database _db;

  @override
  Future<List<Medicine>> getAll({String query = ''}) async {
    final term = query.trim();

    final rows = await _db.query(
      'medicines',
      where: term.isEmpty
          ? null
          : '''
            name LIKE ?
            OR company LIKE ?
            OR category LIKE ?
            OR medicine_type LIKE ?
          ''',
      whereArgs: term.isEmpty ? null : List.filled(4, '%$term%'),
      orderBy: 'name COLLATE NOCASE',
    );

    return rows.map(Medicine.fromMap).toList();
  }

  @override
  Future<int> add(Medicine medicine) async {
    try {
      return await _db.insert(
        'medicines',
        {
          'name': medicine.name.trim(),
          'company': medicine.company.trim(),
          'category': medicine.category,
          'medicine_type': medicine.medicineType,
          'purchase_price_paise': medicine.purchasePricePaise,
          'selling_price_paise': medicine.sellingPricePaise,
          'total_quantity': 0,
        },
      );
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw DuplicateMedicineException();
      }
      rethrow;
    }
  }
}