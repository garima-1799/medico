import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/repositories/patient_repository.dart';
import 'data/repositories/batch_repository.dart';
import 'data/repositories/medicine_repository.dart';
import 'features/home/home_screen.dart';
import 'data/repositories/sales_repository.dart';
import 'data/repositories/dashboard_repository.dart';

class MedicoApp extends StatelessWidget {
  const MedicoApp({
    super.key,
    required this.medicineRepository,
    required this.batchRepository,
    required this.patientRepository,
    required this.salesRepository,
    required this.dashboardRepository
  });

  final MedicineRepository medicineRepository;
  final BatchRepository batchRepository;
  final PatientRepository patientRepository;
  final SalesRepository salesRepository;
  final DashboardRepository dashboardRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MedicineRepository>.value(
          value: medicineRepository,
        ),
        Provider<BatchRepository>.value(
          value: batchRepository,
        ),
        Provider<PatientRepository>.value(
          value: patientRepository,
        ),
        Provider<SalesRepository>.value(
          value: salesRepository,
        ),
        Provider<DashboardRepository>.value(
          value: dashboardRepository,
        ),
      ],
      child: MaterialApp(
        title: 'Medico',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.teal,
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}