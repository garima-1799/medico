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
          : 'name LIKE ? OR company LIKE ? OR category LIKE ? OR medicine_type LIKE ?',
      whereArgs: term.isEmpty ? null : List.filled(4, '%$term%'),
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
