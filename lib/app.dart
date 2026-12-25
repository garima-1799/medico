import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repositories/batch_repository.dart';
import 'data/repositories/medicine_repository.dart';
import 'features/home/home_screen.dart';

class MedicoApp extends StatelessWidget {
  const MedicoApp({
    super.key,
    required this.medicineRepository,
    required this.batchRepository,
  });

  final MedicineRepository medicineRepository;
  final BatchRepository batchRepository;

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
      ],
      child: MaterialApp(
        title: 'Medico',
        theme: ThemeData(
          colorSchemeSeed: Colors.teal,
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}