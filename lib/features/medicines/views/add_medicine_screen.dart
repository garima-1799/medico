import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/add_medicine_view_model.dart';

class AddMedicineScreen extends StatelessWidget {
  const AddMedicineScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => AddMedicineViewModel(context.read()),
    child: const _AddMedicineForm(),
  );
}

class _AddMedicineForm extends StatefulWidget {
  const _AddMedicineForm();
  @override
  State<_AddMedicineForm> createState() => _AddMedicineFormState();
}

class _AddMedicineFormState extends State<_AddMedicineForm> {
  static const _types = [
    'Tablet',
    'Capsule',
    'Syrup',
    'Suspension',
    'Injection',
    'Drops',
    'Ointment',
    'Cream',
    'Gel',
    'Powder',
    'Sachet',
    'Inhaler',
    'Spray',
    'Other'
  ];
  static const _categories = [
    'Analgesic',
    'NSAID',
    'Antibiotic',
    'Antihistamine',
    'Respiratory',
    'Gastrointestinal',
    'Supplement',
    'Antidiabetic',
    'Cardiovascular',
    'Endocrine',
    'Corticosteroid',
    'Antifungal',
    'Antiviral',
    'Antiparasitic',
    'Neurology',
    'Urology',
    'Ophthalmic',
    'Other'
  ];
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _buy = TextEditingController();
  final _sell = TextEditingController();
  String? _type;
  String? _category;

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    _buy.dispose();
    _sell.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<AddMedicineViewModel>();
    final saved = await vm.save(
        name: _name.text,
        company: _company.text,
        medicineType: _type!,
        category: _category!,
        purchasePrice: _buy.text,
        sellingPrice: _sell.text);
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddMedicineViewModel>();
    final required = vm.validateRequired;
    return Scaffold(
      appBar: AppBar(title: const Text('Add medicine')),
      body: Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                    labelText: 'Medicine name *', border: OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
                validator: required),
            const SizedBox(height: 12),
            TextFormField(
                controller: _company,
                decoration: const InputDecoration(
                    labelText: 'Company *', border: OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
                validator: required),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
                value: _type,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Medicine type *', border: OutlineInputBorder()),
                items: _types
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() => _type = v),
                validator: (v) => v == null ? 'Select medicine type' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
                value: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Therapeutic category *',
                    border: OutlineInputBorder()),
                items: _categories
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v),
                validator: (v) => v == null ? 'Select category' : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _buy,
                decoration: const InputDecoration(
                    labelText: 'Purchase price (₹) *',
                    border: OutlineInputBorder()),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: vm.validatePrice),
            const SizedBox(height: 12),
            TextFormField(
                controller: _sell,
                decoration: const InputDecoration(
                    labelText: 'Selling price / MRP (₹) *',
                    border: OutlineInputBorder()),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: vm.validatePrice),
            if (vm.errorMessage != null)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(vm.errorMessage!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 20),
            FilledButton(
                onPressed: vm.isSaving ? null : _submit,
                child: vm.isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save medicine')),
          ])),
    );
  }
}
