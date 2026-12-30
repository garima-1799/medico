import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/medicine.dart';
import '../view_models/medicine_list_view_model.dart';
import 'add_medicine_screen.dart';
import 'medicine_details_screen.dart';
import '../../stock/view/receive_stock_screen.dart';
import '../../../data/repositories/medicine_repository.dart';
import '../../../data/repositories/batch_repository.dart';
import 'dart:convert';

class MedicineListScreen extends StatefulWidget {
  const MedicineListScreen({super.key});

  @override
  State<MedicineListScreen> createState() => MedicineListScreenState();
}

class MedicineListScreenState extends State<MedicineListScreen> {
  late final MedicineListViewModel _viewModel;

  @override
  void initState() {
    super.initState();

    _viewModel = MedicineListViewModel(
      context.read<MedicineRepository>(),
      context.read<BatchRepository>(),
    );

    _viewModel.load();
  }

  // Called whenever the user returns to the Medicine tab.
  Future<void> refresh() async {
    await _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: const _MedicineListView(),
    );
  }
}

class _MedicineListView extends StatefulWidget {
  const _MedicineListView();
  @override
  State<_MedicineListView> createState() => _MedicineListViewState();
}

class _MedicineListViewState extends State<_MedicineListView> {
  bool _tableView = false;
  bool _searchExpanded = false;
  bool _showFilters = false;
  String _selectedFilterCategory = 'Expiry';

  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildFilterOverlay(MedicineListViewModel vm) {
    final categories = [
      'Expiry',
      'Quantity',
      'Selling Price',
      'Purchase Price',
    ];

    return Material(
      elevation: 12,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: vm.clearTableFilters,
                    child: const Text('Clear all'),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _showFilters = false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                children: [
                  // Selected category options on the left.
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: _buildSelectedFilterOptions(vm),
                    ),
                  ),

                  const VerticalDivider(width: 1),

                  // Category navigation on the right.
                  SizedBox(
                    width: 135,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: categories.map((category) {
                        final selected = _selectedFilterCategory == category;

                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedFilterCategory = category;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 18,
                            ),
                            color: selected
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Colors.transparent,
                            child: Text(
                              category,
                              style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: selected
                                    ? Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    setState(() => _showFilters = false);
                  },
                  child: const Text('Done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFilterOptions(MedicineListViewModel vm) {
    Widget option(
        String title, String value, Set<String> selected, VoidCallback onTap) {
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title),
        value: selected.contains(value),
        onChanged: (_) => onTap(),
      );
    }

    switch (_selectedFilterCategory) {
      case 'Expiry':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Expiry', style: TextStyle(fontWeight: FontWeight.bold)),
            option('Expiring in 15 days', '15', vm.expiryFilters,
                () => vm.toggleExpiryFilter('15')),
            option('Expiring in 30 days', '30', vm.expiryFilters,
                () => vm.toggleExpiryFilter('30')),
            option('Expiring in 90 days', '90', vm.expiryFilters,
                () => vm.toggleExpiryFilter('90')),
            option('Expired', 'expired', vm.expiryFilters,
                () => vm.toggleExpiryFilter('expired')),
          ],
        );

      case 'Quantity':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Quantity',
                style: TextStyle(fontWeight: FontWeight.bold)),
            option('Below 30', 'below30', vm.quantityFilters,
                () => vm.toggleQuantityFilter('below30')),
            option('30 - 50', '30-50', vm.quantityFilters,
                () => vm.toggleQuantityFilter('30-50')),
            option('50 - 100', '50-100', vm.quantityFilters,
                () => vm.toggleQuantityFilter('50-100')),
          ],
        );

      case 'Selling Price':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Selling Price',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Text(
              '₹${vm.sellingMin.round()} - ₹${vm.sellingMax.round()}',
            ),
            RangeSlider(
              min: 0,
              max: 1000,
              divisions: 100,
              values: RangeValues(vm.sellingMin, vm.sellingMax),
              onChanged: (range) {
                vm.setSellingPriceRange(range.start, range.end);
              },
            ),
          ],
        );

      case 'Purchase Price':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Purchase Price',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Text(
              '₹${vm.purchaseMin.round()} - ₹${vm.purchaseMax.round()}',
            ),
            RangeSlider(
              min: 0,
              max: 1000,
              divisions: 100,
              values: RangeValues(vm.purchaseMin, vm.purchaseMax),
              onChanged: (range) {
                vm.setPurchasePriceRange(range.start, range.end);
              },
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _openAdd(BuildContext context) async {
    final vm = context.read<MedicineListViewModel>();
    final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AddMedicineScreen()));
    if (result == true && context.mounted) await vm.load();
  }

  Future<void> _openStock(BuildContext context) async {
    final vm = context.read<MedicineListViewModel>();
    final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const ReceiveStockScreen()));
    if (result == true && context.mounted) await vm.load();
  }

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.medication_outlined),
                  title: const Text('Add New Medicine'),
                  subtitle:
                      const Text('Add medicine details and default prices'),
                  onTap: () => Navigator.pop(sheetContext, 'add')),
              ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: const Text('Update Stock'),
                  subtitle:
                      const Text('Receive stock for an existing medicine'),
                  onTap: () => Navigator.pop(sheetContext, 'stock')),
              const SizedBox(height: 8),
            ])));
    if (!mounted || !context.mounted) return;
    if (action == 'add') await _openAdd(context);
    if (action == 'stock') await _openStock(context);
  }

  Widget _buildSearchBar(MedicineListViewModel vm) {
    return Expanded(
      child: TextField(
        decoration: InputDecoration(
          hintText: _tableView
              ? 'Search name, batch, qty:10-100, sell:20-50, buy:10-30'
              : 'Search medicine, batch ID, company, category...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              vm.search('');
              FocusScope.of(context).unfocus();
            },
          ),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: vm.search,
      ),
    );
  }
  /*Widget _buildTableFilters(MedicineListViewModel vm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          */ /*Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search name, batch, date, price, expiry...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: vm.search,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Clear filters',
                onPressed: vm.clearTableFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
              ),
            ],
          ),*/ /*
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search medicine, batch, date, price, expiry...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    context.read<MedicineListViewModel>().search('');
                  },
                ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: context.read<MedicineListViewModel>().search,
            ),
          ),
          // const SizedBox(height: 8),
          */ /* Row(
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
          ),*/ /*
        ],
      ),
    );
  }*/

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MedicineListViewModel>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showActions(context),
        tooltip: 'Add medicine or update stock',
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Toolbar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Spacer(),
                      if (_searchExpanded)
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            decoration: InputDecoration(
                              hintText: 'Search medicine, company, batch...',
                              isDense: true,
                              border: const OutlineInputBorder(),
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _searchController.clear();
                                  vm.search('');
                                  FocusScope.of(context).unfocus();

                                  setState(() {
                                    _searchExpanded = false;
                                  });
                                },
                              ),
                            ),
                            onChanged: vm.search,
                          ),
                        )
                      else ...[
                        IconButton(
                          tooltip: 'Search',
                          icon: const Icon(Icons.search),
                          onPressed: () {
                            setState(() {
                              _searchExpanded = true;
                            });
                          },
                        ),
                        if (_tableView)
                          IconButton(
                            tooltip: 'Filter',
                            icon: Icon(
                              Icons.filter_list,
                              color: vm.hasActiveFilters
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                            onPressed: () {
                              setState(() {
                                _showFilters = !_showFilters;
                                _selectedFilterCategory = 'Expiry';
                              });
                            },
                          ),
                        IconButton(
                          tooltip: _tableView ? 'Card view' : 'Table view',
                          icon: Icon(
                            _tableView
                                ? Icons.grid_view_rounded
                                : Icons.table_chart_rounded,
                          ),
                          onPressed: () {
                            setState(() {
                              _tableView = !_tableView;
                              _showFilters = false;
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                // Medicine content
                Expanded(
                  child: _content(vm),
                ),
              ],
            ),

            // Filter overlay
            if (_showFilters) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _showFilters = false;
                    });
                  },
                  child: Container(
                    color: Colors.black54,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.92,
                  heightFactor: 1,
                  child: _buildFilterOverlay(vm),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _content(MedicineListViewModel vm) {
    if (vm.errorMessage != null) return Center(child: Text(vm.errorMessage!));
    if (vm.isLoading && vm.medicines.isEmpty)
      return const Center(child: CircularProgressIndicator());
    /* if (_tableView) {
      return Column(
        children: [
          if (_showFilters) _buildTableFilters(vm),
          Expanded(child: _table(vm)),
        ],
      );
    }*/
    if (_tableView) {
      return _table(vm);
    }
    if (vm.medicines.isEmpty)
      return Center(
          child: Text(vm.isSearching
              ? 'No medicines found'
              : 'No medicines added yet'));
    return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
        itemCount: vm.medicines.length,
        itemBuilder: (context, index) {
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
                        '${medicine.totalQuantity}',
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
    if (vm.inventoryRows.isEmpty) {
      return Center(
        child: Text(
          vm.isSearching
              ? 'No matching medicines found'
              : 'No medicines available',
        ),
      );
    }

    if (vm.filteredInventoryRows.isEmpty) {
      return const Center(
        child: Text('No matching records found'),
      );
    }

    const headers = [
      'Med ID',
      'Medicine Name',
      'Company',
      'Type',
      'Category',
      'Total Quantity',
      'Batches',
    ];

    void showBatchJson(Map<String, Object?> row) {
      final json = row['batches_json']?.toString() ?? '[]';

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('${row['medicine_name']} - Batches'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: SelectableText(
                const JsonEncoder.withIndent('  ').convert(
                  jsonDecode(json),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: DataTable(
            columns: headers
                .map(
                  (header) => DataColumn(
                    label: Text(
                      header,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
                .toList(),
            rows: vm.filteredInventoryRows.map((row) {
              final batches = jsonDecode(
                row['batches_json']?.toString() ?? '[]',
              ) as List;

              return DataRow(
                cells: [
                  DataCell(
                    Text('${row['medicine_id']}'),
                  ),
                  DataCell(
                    SizedBox(
                      width: 180,
                      child: Text(
                        '${row['medicine_name']}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(Text('${row['company'] ?? ''}')),
                  DataCell(Text('${row['medicine_type'] ?? 'Other'}')),
                  DataCell(Text('${row['category'] ?? ''}')),
                  DataCell(
                    Text('${row['total_medicine_quantity'] ?? 0}'),
                  ),
                  DataCell(
                    TextButton.icon(
                      onPressed: () => showBatchJson(row),
                      icon: const Icon(Icons.data_object),
                      label: Text('${batches.length} batches'),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  /* void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Consumer<MedicineListViewModel>(
          builder: (context, vm, child) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.80,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: _buildTableFilters(vm),
                    ),
                  ),

                  const Divider(height: 1),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            _showFilters = !_showFilters;
                            _selectedFilterCategory = 'Expiry';
                          });
                        },
                        child: const Text('Done'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }*/

  void _openMedicineFromRow(BuildContext context, MedicineListViewModel vm,
      Map<String, Object?> row) {
    final id = (row['medicine_id'] as num?)?.toInt();
    for (final medicine in vm.medicines) {
      if (medicine.id == id) {
        _openDetails(context, medicine);
        return;
      }
    }
  }

  void _openDetails(BuildContext context, Medicine medicine) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => MedicineDetailsScreen(medicine: medicine)));
  }
}
