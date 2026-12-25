
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/receive_stock_view_model.dart';

class ReceiveStockScreen extends StatelessWidget {
  const ReceiveStockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ReceiveStockViewModel(
        context.read(),
        context.read(),
      )..loadMedicines(),
      child: const _ReceiveStockForm(),
    );
  }
}

class _ReceiveStockForm extends StatefulWidget {
  const _ReceiveStockForm();

  @override
  State<_ReceiveStockForm> createState() => _ReceiveStockFormState();
}

class _ReceiveStockFormState extends State<_ReceiveStockForm> {
  final _formKey = GlobalKey<FormState>();

  final _batchNumber = TextEditingController();
  final _quantity = TextEditingController();
  final _buyPrice = TextEditingController();
  final _sellPrice = TextEditingController();

  DateTime? _expiryDate;

  @override
  void dispose() {
    _batchNumber.dispose();
    _quantity.dispose();
    _buyPrice.dispose();
    _sellPrice.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _pickExpiryDate(FormFieldState<DateTime> field) async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
    );

    if (date != null) {
      field.didChange(date);
      setState(() => _expiryDate = date);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final viewModel = context.read<ReceiveStockViewModel>();

    final saved = await viewModel.saveBatch(
      batchNumber: _batchNumber.text,
      expiryDate: _expiryDate!,
      quantity: _quantity.text,
      buyPrice: _buyPrice.text,
      sellPrice: _sellPrice.text,
    );

    if (saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReceiveStockViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Stock'),
      ),
      body: viewModel.isLoading
          ? const Center(child: CircularProgressIndicator())
          : viewModel.errorMessage != null &&
          viewModel.medicines.isEmpty
          ? Center(child: Text(viewModel.errorMessage!))
          : viewModel.medicines.isEmpty
          ? const Center(
        child: Text(
          'No medicines available. Add a medicine first.',
        ),
      )
          : Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                value: viewModel.selectedMedicineId,
                decoration: const InputDecoration(
                  labelText: 'Select medicine *',
                  border: OutlineInputBorder(),
                ),
                items: viewModel.medicines.map((medicine) {
                  return DropdownMenuItem<int>(
                    value: medicine.id,
                    child: Text(
                      '${medicine.name} · ${medicine.company}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: viewModel.selectMedicine,
                validator: (value) =>
                value == null ? 'Select a medicine' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _batchNumber,
                decoration: const InputDecoration(
                  labelText: 'Batch number *',
                  hintText: 'e.g. DL241',
                  border: OutlineInputBorder(),
                ),
                textCapitalization:
                TextCapitalization.characters,
                validator: viewModel.validateRequired,
              ),
              const SizedBox(height: 16),

              FormField<DateTime>(
                validator: (value) => value == null
                    ? 'Select expiry date'
                    : null,
                builder: (field) {
                  return Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _pickExpiryDate(field),
                        icon: const Icon(
                          Icons.calendar_month,
                        ),
                        label: Text(
                          _expiryDate == null
                              ? 'Select expiry date *'
                              : 'Expiry: ${_formatDate(_expiryDate!)}',
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(
                            double.infinity,
                            52,
                          ),
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            top: 6,
                          ),
                          child: Text(
                            field.errorText!,
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _quantity,
                decoration: const InputDecoration(
                  labelText: 'Quantity (strips) *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: viewModel.validateQuantity,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _buyPrice,
                decoration: const InputDecoration(
                  labelText: 'Purchase price (₹) *',
                  hintText: 'e.g. 24.50',
                  border: OutlineInputBorder(),
                ),
                keyboardType:
                const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: viewModel.validatePrice,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _sellPrice,
                decoration: const InputDecoration(
                  labelText: 'Selling price / MRP (₹) *',
                  hintText: 'e.g. 32.00',
                  border: OutlineInputBorder(),
                ),
                keyboardType:
                const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: viewModel.validatePrice,
              ),
              const SizedBox(height: 24),

              if (viewModel.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    viewModel.errorMessage!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),

              FilledButton(
                onPressed: viewModel.isSaving
                    ? null
                    : _submit,
                child: viewModel.isSaving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Text('Save Batch'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
