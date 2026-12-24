import 'package:flutter_test/flutter_test.dart';
import 'package:medico/data/repositories/medicine_repository.dart';
import 'package:medico/features/medicines/view_models/add_medicine_view_model.dart';
import 'package:medico/features/medicines/view_models/medicine_list_view_model.dart';
import 'package:medico/models/medicine.dart';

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
  late FakeMedicineRepository repository;

  setUp(() {
    repository = FakeMedicineRepository();
  });

  Future<bool> addDolo(
      AddMedicineViewModel viewModel,
      ) {
    return viewModel.save(
      name: ' Dolo 650 ',
      company: 'Micro Labs',
      category: 'Tablet',
    );
  }

  test('saves medicine with trimmed text', () async {
    final viewModel = AddMedicineViewModel(repository);

    expect(await addDolo(viewModel), isTrue);
    expect(repository.saved.single.name, 'Dolo 650');
    expect(repository.saved.single.lowStockLevel, Medicine.defaultLowStockLevel);
  });

  test('rejects duplicate medicine', () async {
    final viewModel = AddMedicineViewModel(repository);
    await addDolo(viewModel);

    expect(await addDolo(viewModel), isFalse);
    expect(
      viewModel.errorMessage,
      contains('already exists'),
    );
    expect(repository.saved, hasLength(1));
  });

  test('search filters by medicine name or company', () async {
    await addDolo(AddMedicineViewModel(repository));

    final viewModel = MedicineListViewModel(repository);

    await viewModel.search('dolo');
    expect(viewModel.medicines, hasLength(1));

    await viewModel.search('micro');
    expect(viewModel.medicines, hasLength(1));

    await viewModel.search('xyz');
    expect(viewModel.medicines, isEmpty);
  });
}
