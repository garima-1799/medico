import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/medicine.dart';
import '../view_models/receive_stock_view_model.dart';

class ReceiveStockScreen extends StatelessWidget {
  const ReceiveStockScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) =>
            ReceiveStockViewModel(context.read(), context.read())
              ..loadMedicines(),
        child: const _ReceiveStockForm(),
      );
}

class _ReceiveStockForm extends StatefulWidget {
  const _ReceiveStockForm();
  @override
  State<_ReceiveStockForm> createState() => _ReceiveStockFormState();
}

class _ReceiveStockFormState extends State<_ReceiveStockForm> {
  final _formKey = GlobalKey<FormState>();
  final _batchId = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  DateTime? _expiryDate;
  @override
  void dispose() {
    _batchId.dispose();
    _quantity.dispose();
    super.dispose();
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickExpiry(FormFieldState<DateTime> field) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
        context: context,
        initialDate: _expiryDate ?? now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 20));
    if (picked != null) {
      field.didChange(picked);
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await context.read<ReceiveStockViewModel>().saveBatch(
        batchNumber: _batchId.text,
        expiryDate: _expiryDate!,
        quantity: _quantity.text);
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReceiveStockViewModel>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Update Stock')),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.medicines.isEmpty
              ? Center(
                  child: Text(vm.errorMessage ??
                      'No medicines available. Add a medicine first.'))
              : Form(
                  key: _formKey,
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    FormField<int>(
                        validator: (v) =>
                            v == null ? 'Select a medicine' : null,
                        builder: (field) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DropdownButtonFormField<int>(
                                      value: vm.selectedMedicineId,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Select medicine *',
                                          border: OutlineInputBorder()),
                                      items: vm.medicines
                                          .map((m) => DropdownMenuItem(
                                              value: m.id,
                                              child: Text(
                                                  '${m.name} · ${m.company}',
                                                  overflow:
                                                      TextOverflow.ellipsis)))
                                          .toList(),
                                      onChanged: (id) {
                                        vm.selectMedicine(id);
                                        field.didChange(id);
                                      }),
                                  if (field.hasError)
                                    Padding(
                                        padding: const EdgeInsets.only(
                                            top: 6, left: 12),
                                        child: Text(field.errorText!,
                                            style: TextStyle(
                                                color: theme.colorScheme.error,
                                                fontSize: 12))),
                                ])),
                    if (vm.selectedMedicine != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Card(
                              child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            'Default prices from medicine catalogue',
                                            style: theme.textTheme.titleSmall),
                                        const SizedBox(height: 6),
                                        Text(
                                            'Buying: ₹${(vm.selectedMedicine!.purchasePricePaise / 100).toStringAsFixed(2)}  ·  Selling: ₹${(vm.selectedMedicine!.sellingPricePaise / 100).toStringAsFixed(2)}'),
                                      ])))),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: _batchId,
                        decoration: const InputDecoration(
                            labelText: 'Batch ID *',
                            hintText: 'e.g. DL241',
                            border: OutlineInputBorder()),
                        textCapitalization: TextCapitalization.characters,
                        validator: vm.validateRequired),
                    const SizedBox(height: 16),
                    FormField<DateTime>(
                        validator: (v) =>
                            v == null ? 'Select expiry date' : null,
                        builder: (field) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  OutlinedButton.icon(
                                      onPressed: () => _pickExpiry(field),
                                      icon: const Icon(Icons.calendar_month),
                                      label: Text(_expiryDate == null
                                          ? 'Select expiry date *'
                                          : 'Expiry: ${_date(_expiryDate!)}'),
                                      style: OutlinedButton.styleFrom(
                                          minimumSize:
                                              const Size(double.infinity, 52),
                                          alignment: Alignment.centerLeft)),
                                  if (field.hasError)
                                    Padding(
                                        padding: const EdgeInsets.only(
                                            top: 6, left: 12),
                                        child: Text(field.errorText!,
                                            style: TextStyle(
                                                color: theme.colorScheme.error,
                                                fontSize: 12))),
                                ])),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: _quantity,
                        decoration: const InputDecoration(
                            labelText: 'Quantity (strips) *',
                            border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        validator: vm.validateQuantity),
                    if (vm.errorMessage != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(vm.errorMessage!,
                              style:
                                  TextStyle(color: theme.colorScheme.error))),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: vm.isSaving ? null : _submit,
                        child: vm.isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Save Stock')),
                  ])),
    );
  }
}
