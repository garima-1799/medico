import 'package:flutter_test/flutter_test.dart';
import 'package:medico/data/repositories/medicine_repository.dart';
import 'package:medico/features/medicines/view_models/add_medicine_view_model.dart';
import 'package:medico/features/medicines/view_models/medicine_list_view_model.dart';
import 'package:medico/models/medicine.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeMedicineRepository implements MedicineRepository {
  final saved = <Medicine>[];

  @override
  Future<List<Medicine>> getAll({String query = ''}) async => saved
      .where((m) =>
          m.name.toLowerCase().contains(query.toLowerCase()) ||
          m.company.toLowerCase().contains(query.toLowerCase()))
      .toList();

  @override
  Future<int> add(Medicine medicine) async {
    if (saved.any(
      (m) =>
          m.name.toLowerCase() == medicine.name.toLowerCase() &&
          m.company.toLowerCase() == medicine.company.toLowerCase(),
    )) {
      throw DuplicateMedicineException();
    }

    saved.add(medicine);
    return saved.length;
  }
}

void main() {
  test('Medico test environment is available', () {
    expect(1 + 1, 2);
  });
}

