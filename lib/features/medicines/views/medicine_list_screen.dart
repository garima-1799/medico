
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/medicine_list_view_model.dart';
import 'add_medicine_screen.dart';
import 'medicine_details_screen.dart';

class MedicineListScreen extends StatelessWidget {
  const MedicineListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MedicineListViewModel(context.read())..load(),
      child: const _MedicineListView(),
    );
  }
}

class _MedicineListView extends StatelessWidget {
  const _MedicineListView();

  Future<void> _openAddScreen(BuildContext context) async {
    final viewModel = context.read<MedicineListViewModel>();

    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const AddMedicineScreen(),
      ),
    );

    if (added == true && context.mounted) {
      await viewModel.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MedicineListViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddScreen(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Medicine'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search medicines',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: viewModel.search,
            ),
          ),
          Expanded(
            child: _buildList(viewModel),
          ),
        ],
      ),
    );
  }

  Widget _buildList(MedicineListViewModel viewModel) {
    if (viewModel.errorMessage != null) {
      return Center(
        child: Text(viewModel.errorMessage!),
      );
    }

    final medicines = viewModel.medicines;

    if (medicines.isEmpty) {
      if (viewModel.isLoading) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      return Center(
        child: Text(
          viewModel.isSearching
              ? 'No medicines found'
              : 'No medicines added yet',
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: medicines.length,
      itemBuilder: (context, index) {
        final medicine = medicines[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MedicineDetailsScreen(
                    medicine: medicine,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    medicine.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    medicine.company,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.medication_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(medicine.category),
                      const Spacer(),
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
