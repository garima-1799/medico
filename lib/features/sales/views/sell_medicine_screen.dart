import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../view_models/sell_medicine_view_model.dart';

class SellMedicineScreen extends StatelessWidget {
  const SellMedicineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SellMedicineViewModel(
        context.read<MedicineRepository>(),
        context.read<BatchRepository>(),
        context.read<SalesRepository>(),
      )..loadMedicines(),
      child: const _SellMedicineContent(),
    );
  }
}

class _SellMedicineContent extends StatefulWidget {
  const _SellMedicineContent();

  @override
  State<_SellMedicineContent> createState() => _SellMedicineContentState();
}

class _SellMedicineContentState extends State<_SellMedicineContent> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _quantity = TextEditingController(text: '1');

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _address.dispose();
    _quantity.dispose();
    super.dispose();
  }

 /* void _updateQuantity(int change) {
    final current = int.tryParse(_quantity.text) ?? 1;
    final updated = (current + change).clamp(1, 999999);

    _quantity.text = updated.toString();
  }*/

  String _rupees(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }

  String _formatExpiry(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  void _addMedicine() {
    final viewModel = context.read<SellMedicineViewModel>();

    final added = viewModel.addToCart();

    if (!added) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.errorMessage ?? 'Could not add strip.',
          ),
        ),
      );
    }
  }

  Future<void> _completeSale() async {
    if (!_formKey.currentState!.validate()) return;

    final viewModel = context.read<SellMedicineViewModel>();

    final saved = await viewModel.completeSale(
      name: _name.text,
      age: _age.text,
      phone: _phone.text,
      address: _address.text,
    );

    if (!mounted) return;

    if (saved) {
      // Clear all patient fields.
      _name.clear();
      _age.clear();
      _phone.clear();
      _address.clear();

      // Reset quantity to default.
      _quantity.text = '1';

      // Clear medicine selection, batch selection and cart.
      viewModel.resetSaleForm();

      // Reset form validation messages.
      _formKey.currentState?.reset();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sale completed successfully.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SellMedicineViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sell Medicine'),
      ),
      body: viewModel.isLoading && viewModel.medicines.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Patient details',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Patient name *',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: viewModel.validateRequired,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _age,
                    decoration: const InputDecoration(
                      labelText: 'Age *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: viewModel.validateAge,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    validator: viewModel.validatePhone,
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _address,
                    decoration: const InputDecoration(
                      labelText: 'Address (optional)',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 28),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Medicine details',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  if (viewModel.medicines.isEmpty)
                    const Text(
                      'No medicines available. Add medicine and stock first.',
                      style: TextStyle(color: Colors.red),
                    )
                  else
                    DropdownButtonFormField<int>(
                      value: viewModel.selectedMedicine?.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Medicine Name *',
                        border: OutlineInputBorder(),
                      ),
                      items: viewModel.medicines.map((medicine) {
                        return DropdownMenuItem<int>(
                          value: medicine.id,
                          child: Text(
                            medicine.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged:
                          viewModel.isLoading ? null : viewModel.selectMedicine,
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: viewModel.selectedBatch?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Batch *',
                      border: OutlineInputBorder(),
                    ),
                    items: viewModel.batches.map((batch) {
                      return DropdownMenuItem<int>(
                        value: batch.id,
                        child: Text(
                          'Batch: ${batch.batchNumber} | '
                              'Expiry: ${_formatExpiry(batch.expiryDate)} | '
                              'Available: ${batch.quantityStrips}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: viewModel.batches.isEmpty
                        ? null
                        : viewModel.selectBatch,
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: viewModel.selectedStripId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Strip ID *',
                      border: OutlineInputBorder(),
                    ),
                    items: viewModel.availableStripIds.map((stripId) {
                      return DropdownMenuItem<String>(
                        value: stripId,
                        child: Text(stripId),
                      );
                    }).toList(),
                    onChanged: viewModel.availableStripIds.isEmpty
                        ? null
                        : viewModel.selectStrip,
                  ),
                  if (viewModel.selectedMedicine != null &&
                      viewModel.batches.isEmpty &&
                      !viewModel.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No unexpired stock available for this medicine.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  if (viewModel.selectedBatch != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            _infoRow(
                              'Available stock',
                              '${viewModel.selectedBatch!.quantityStrips} strips',
                            ),
                            const SizedBox(height: 8),
                            _infoRow(
                              'Unit price',
                              _rupees(
                                viewModel.selectedBatch!.sellPricePaise,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quantity (strips)',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                         /* IconButton.filledTonal(
                            onPressed: () => _updateQuantity(-1),
                            icon: const Icon(Icons.remove),
                          ),*/
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _quantity,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          /*const SizedBox(width: 12),
                          IconButton.filledTonal(
                            onPressed: () => _updateQuantity(1),
                            icon: const Icon(Icons.add),
                          ),*/
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: viewModel.isSaving ? null : _addMedicine,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Add Strip to Bill'),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  Text(
                    'Bill items',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (viewModel.cart.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('No medicines added yet.'),
                      ),
                    )
                  else
                    ...viewModel.cart.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;

                      return Card(
                        child: ListTile(
                          title: Text(item.medicine.name),
                          subtitle: Text(
                            '${item.quantity} strips × '
                                '${_rupees(item.batch.sellPricePaise)}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _rupees(item.totalPaise),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              InkWell(
                                onTap: () => viewModel.removeFromCart(index),
                                child: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  Card(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total amount',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _rupees(viewModel.totalPaise),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (viewModel.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      viewModel.errorMessage!,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: viewModel.isSaving || viewModel.cart.isEmpty
                        ? null
                        : _completeSale,
                    child: viewModel.isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Confirm Sale'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
