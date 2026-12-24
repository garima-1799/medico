import 'package:sqflite/sqflite.dart';

import '../../models/medicine.dart';

class DuplicateMedicineException implements Exception {}

/// View models depend on this interface, so tests can use a fake.
abstract class MedicineRepository {
  Future<List<Medicine>> getAll({String query = ''});

  /// Returns the new ID. Throws [DuplicateMedicineException] if the same
  /// name and company already exist.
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
      where: term.isEmpty ? null : 'name LIKE ? OR company LIKE ?',
      whereArgs: term.isEmpty ? null : ['%$term%', '%$term%'],
      orderBy: 'name',
    );
    return rows.map(Medicine.fromMap).toList();
  }

  @override
  Future<int> add(Medicine medicine) async {
    try {
      return await _db.insert('medicines', medicine.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw DuplicateMedicineException();
      rethrow;
    }
  }
}
