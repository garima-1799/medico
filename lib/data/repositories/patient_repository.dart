
import 'package:sqflite/sqflite.dart';

import '../../models/patient.dart';

abstract class PatientRepository {
  Future<int> addPatient(Patient patient);

  Future<List<Patient>> getPatientsByPhone(String phone);

  Future<Patient?> getPatientById(int id);
}

class SqlitePatientRepository implements PatientRepository {
  SqlitePatientRepository(this._db);

  final Database _db;

  @override
  Future<int> addPatient(Patient patient) async {
    return _db.insert(
      'patients',
      patient.toMap(),
    );
  }

  @override
  Future<List<Patient>> getPatientsByPhone(String phone) async {
    final rows = await _db.query(
      'patients',
      where: 'phone = ?',
      whereArgs: [phone.trim()],
      orderBy: 'id DESC',
    );

    return rows.map(Patient.fromMap).toList();
  }

  @override
  Future<Patient?> getPatientById(int id) async {
    final rows = await _db.query(
      'patients',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return Patient.fromMap(rows.first);
  }
}
