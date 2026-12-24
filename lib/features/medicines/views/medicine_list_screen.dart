import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/medicine_list_view_model.dart';
import 'add_medicine_screen.dart';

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
      MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
    );
    if (added == true && context.mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MedicineListViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Medicines')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddScreen(context),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name or company',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: viewModel.search,
            ),
          ),
          Expanded(child: _buildList(viewModel)),
        ],
      ),
    );
  }

  Widget _buildList(MedicineListViewModel viewModel) {
    final error = viewModel.errorMessage;
    if (error != null) return Center(child: Text(error));

    final medicines = viewModel.medicines;
    if (medicines.isEmpty) {
      if (viewModel.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Text(
          viewModel.isSearching ? 'No matches' : 'No medicines yet',
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: medicines.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final medicine = medicines[index];
        return ListTile(
          title: Text(medicine.name),
          subtitle: Text('${medicine.company} · ${medicine.category}'),
          trailing: Text('ID ${medicine.id}'),
        );
      },
    );
  }
}
