import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'data/database/app_database.dart';
import 'data/repositories/batch_repository.dart';
import 'data/repositories/medicine_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  final database = await AppDatabase.open();

  runApp(
    MedicoApp(
      medicineRepository: SqliteMedicineRepository(database),
      batchRepository: SqliteBatchRepository(database),
    ),
  );
}