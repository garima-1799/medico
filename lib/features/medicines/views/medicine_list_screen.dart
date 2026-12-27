import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/medicine.dart';
import '../view_models/medicine_list_view_model.dart';
import 'add_medicine_screen.dart';
import 'medicine_details_screen.dart';
import '../../stock/view/receive_stock_screen.dart';

class MedicineListScreen extends StatelessWidget {
  const MedicineListScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => MedicineListViewModel(context.read(), context.read())..load(),
    child: const _MedicineListView(),
  );
}

class _MedicineListView extends StatefulWidget {
  const _MedicineListView();
  @override
  State<_MedicineListView> createState() => _MedicineListViewState();
}

class _MedicineListViewState extends State<_MedicineListView> {
  bool _tableView = false;

  Future<void> _openAdd(BuildContext context) async {
    final vm = context.read<MedicineListViewModel>();
    final result = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const AddMedicineScreen()));
    if (result == true && context.mounted) await vm.load();
  }

  Future<void> _openStock(BuildContext context) async {
    final vm = context.read<MedicineListViewModel>();
    final result = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const ReceiveStockScreen()));
    if (result == true && context.mounted) await vm.load();
  }

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(context: context, showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.medication_outlined), title: const Text('Add New Medicine'), subtitle: const Text('Add medicine details and default prices'), onTap: () => Navigator.pop(sheetContext, 'add')),
        ListTile(leading: const Icon(Icons.inventory_2_outlined), title: const Text('Update Stock'), subtitle: const Text('Receive stock for an existing medicine'), onTap: () => Navigator.pop(sheetContext, 'stock')),
        const SizedBox(height: 8),
      ])));
    if (!mounted || !context.mounted) return;
    if (action == 'add') await _openAdd(context);
    if (action == 'stock') await _openStock(context);
  }
  Widget _buildTableFilters(MedicineListViewModel vm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Filter by Batch ID',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: vm.setBatchFilter,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Clear filters',
                onPressed: vm.clearTableFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: vm.expiryFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Expiry',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All dates')),
                    DropdownMenuItem(value: 'expired', child: Text('Expired')),
                    DropdownMenuItem(value: '30', child: Text('Next 30 days')),
                    DropdownMenuItem(value: '90', child: Text('Next 90 days')),
                  ],
                  onChanged: (value) {
                    if (value != null) vm.setExpiryFilter(value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilterChip(
                  label: const Text('Low stock'),
                  selected: vm.lowStockOnly,
                  onSelected: vm.setLowStockFilter,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MedicineListViewModel>();
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: () => _showActions(context), tooltip: 'Add medicine or update stock', child: const Icon(Icons.add)),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Row(children: [
          Expanded(child: TextField(decoration: const InputDecoration(hintText: 'Search medicines or batch ID',prefixIcon: Icon(Icons.search),border: OutlineInputBorder(),isDense: true), onChanged: vm.search)),
          const SizedBox(width: 8),
          IconButton(
            tooltip: _tableView ? 'Card view' : 'Table view',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 36,
            ),
            padding: const EdgeInsets.all(6),
            onPressed: () {
              setState(() {
                _tableView = !_tableView;
              });
            },
            icon: Icon(
              _tableView ? Icons.grid_view_rounded : Icons.table_chart_rounded,
              size: 23,
            ),
          ),
        ])),
        Expanded(child: _content(vm)),
      ])),
    );
  }

  Widget _content(MedicineListViewModel vm) {
    if (vm.errorMessage != null) return Center(child: Text(vm.errorMessage!));
    if (vm.isLoading && vm.medicines.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_tableView) {
      return Column(
        children: [
          _buildTableFilters(vm),
          Expanded(child: _table(vm)),
        ],
      );
    }    if (vm.medicines.isEmpty) return Center(child: Text(vm.isSearching ? 'No medicines found' : 'No medicines added yet'));
    return ListView.builder(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), itemCount: vm.medicines.length, itemBuilder: (context, index) {
      final medicine = vm.medicines[index];
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          title: Text(
            medicine.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${medicine.company}\n'
                '${medicine.medicineType} · ${medicine.category}',
          ),
          isThreeLine: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${vm.inventoryRows
                        .where((row) =>
                    (row['medicine_id'] as num?)?.toInt() ==
                        medicine.id)
                        .fold<int>(
                      0,
                          (total, row) =>
                      total + ((row['quantity'] as num?)?.toInt() ?? 0),
                    )}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Strips',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: () => _openDetails(context, medicine),
        ),
      );
    });
  }

  Widget _table(MedicineListViewModel vm) {
    if (vm.inventoryRows.isEmpty) return Center(child: Text(vm.isSearching ? 'No matching stock batches found' : 'No stock batches available'));
    if (vm.filteredInventoryRows.isEmpty) {
      return const Center(child: Text('No matching records found'));
    }
    const headers = ['Batch ID','Purchased Date','Med ID','Medicine Name','Company','Type','Category','Selling Price','Buying Price','Quantity'];
    String money(Object? value) => '₹${(((value as num?)?.toInt() ?? 0) / 100).toStringAsFixed(2)}';
    String date(Object? value) {
      if (value == null) return '—';
      final parsed = DateTime.tryParse(value.toString());
      return parsed == null ? '—' : '${parsed.day.toString().padLeft(2,'0')}/${parsed.month.toString().padLeft(2,'0')}/${parsed.year}';
    }
    return Scrollbar(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: SingleChildScrollView(
      child: DataTable(columns: headers.map((h) => DataColumn(label: Text(h,style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
        rows: vm.filteredInventoryRows.map((row) => DataRow(
          cells: [
            DataCell(Text('${row['batch_id'] ?? '—'}')),
            DataCell(Text(date(row['purchased_date']))),
            DataCell(Text('${row['medicine_id'] ?? '—'}')),
            DataCell(
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: Text(
                  '${row['medicine_name'] ?? ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            DataCell(Text('${row['company'] ?? ''}')),
            DataCell(Text('${row['medicine_type'] ?? 'Other'}')),
            DataCell(Text('${row['category'] ?? ''}')),
            DataCell(Text(money(row['sell_price_paise']))),
            DataCell(Text(money(row['buy_price_paise']))),
            DataCell(Text('${row['quantity'] ?? 0}')),
          ],
        )).toList(),
    ))));
  }

  void _openMedicineFromRow(BuildContext context, MedicineListViewModel vm, Map<String,Object?> row) {
    final id = (row['medicine_id'] as num?)?.toInt();
    for (final medicine in vm.medicines) { if (medicine.id == id) { _openDetails(context, medicine); return; } }
  }

  void _openDetails(BuildContext context, Medicine medicine) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MedicineDetailsScreen(medicine: medicine)));
  }
}
