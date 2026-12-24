import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  static const _categories = [
    'Tablet',
    'Syrup',
    'Injection',
    'Capsule',
    'Ointment',
    'Drops',
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _category = TextEditingController();
  String? _selectedCategory;

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final saved = await context.read<AddMedicineViewModel>().save(
          name: _name.text,
          company: _company.text,
          category: _selectedCategory!,
        );

    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AddMedicineViewModel>();
    final error = viewModel.errorMessage;
    final colors = Theme.of(context).colorScheme;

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
                  labelText: 'Medicine name',
                  hintText: 'e.g. Dolo 650',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: viewModel.validateRequired,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _company,
                decoration: const InputDecoration(
                  labelText: 'Company',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: viewModel.validateRequired,
              ),
              const SizedBox(height: 20),
              Text(
                'Category *',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              FormField<String>(
                initialValue: _selectedCategory,
                validator: (value) =>
                    value == null ? 'Please select a category' : null,
                builder: (field) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _categories.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2.25,
                        ),
                        itemBuilder: (context, index) {
                          final category = _categories[index];
                          final selected = field.value == category;

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              field.didChange(category);
                              setState(() {
                                _selectedCategory = category;
                              });
                            },
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? colors.primary
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? colors.primary
                                      : colors.outlineVariant,
                                ),
                              ),
                              child: Text(
                                category,
                                style: TextStyle(
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, left: 12),
                          child: Text(
                            field.errorText!,
                            style: TextStyle(
                              color: colors.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    error,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              FilledButton(
                onPressed: viewModel.isSaving ? null : _submit,
                child: viewModel.isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save medicine'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
