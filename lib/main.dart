import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:medico/data/repositories/dashboard_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'data/database/app_database.dart';
import 'data/database/medicine_catalog.dart';
import 'data/repositories/batch_repository.dart';
import 'data/repositories/medicine_repository.dart';
import 'data/repositories/patient_repository.dart';
import 'data/repositories/sales_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  final database = await AppDatabase.open();

  try {
    await MedicineCatalog.seed(database);
  } catch (e, stackTrace) {
    debugPrint('MEDICINE SEED ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
  }

  final dashboardRepository = SqliteDashboardRepository(database);

  runApp(
    MedicoApp(
      medicineRepository: SqliteMedicineRepository(database),
      batchRepository: SqliteBatchRepository(database),
      patientRepository: SqlitePatientRepository(database),
      salesRepository: SqliteSalesRepository(database),
      dashboardRepository: dashboardRepository,
    ),
  );
}