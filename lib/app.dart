import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/repositories/medicine_repository.dart';
import 'features/home/home_screen.dart';

class MedicoApp extends StatelessWidget {
  const MedicoApp({super.key, required this.medicineRepository});

  final MedicineRepository medicineRepository;

  @override
  Widget build(BuildContext context) {
    // Repositories sit above MaterialApp so every route can read them.
    return Provider<MedicineRepository>.value(
      value: medicineRepository,
      child: MaterialApp(
        title: 'Medico',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const HomeScreen(),
      ),
    );
  }
}
