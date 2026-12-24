import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../models/medicine.dart';
import '../view_models/add_medicine_view_model.dart';

class AddMedicineScreen extends StatelessWidget {
  const AddMedicineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AddMedicineViewModel(context.read()),
      child: const _AddMedicineForm(),
    );
  }
}

class _AddMedicineForm extends StatefulWidget {
  const _AddMedicineForm();

  @override
  State<_AddMedicineForm> createState() => _AddMedicineFormState();
}

class _AddMedicineFormState extends State<_AddMedicineForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _category = TextEditingController();
  final _lowStock =
      TextEditingController(text: '${Medicine.defaultLowStockLevel}');

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    _category.dispose();
    _lowStock.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final saved = await context.read<AddMedicineViewModel>().save(
          name: _name.text,
          company: _company.text,
          category: _category.text,
          lowStockLevel: _lowStock.text,
        );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AddMedicineViewModel>();
    final error = viewModel.errorMessage;

    return Scaffold(
      appBar: AppBar(title: const Text('Add medicine')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Name with strength, e.g. Dolo 650',
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: viewModel.validateRequired,
              ),
              TextFormField(
                controller: _company,
                decoration: const InputDecoration(labelText: 'Company'),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: viewModel.validateRequired,
              ),
              TextFormField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: viewModel.validateRequired,
              ),
              TextFormField(
                controller: _lowStock,
                decoration: const InputDecoration(
                  labelText: 'Low stock alert below (strips)',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: viewModel.validateLowStockLevel,
              ),
              const SizedBox(height: 16),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    error,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              FilledButton(
                onPressed: viewModel.isSaving ? null : _submit,
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
