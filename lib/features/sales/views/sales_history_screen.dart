
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/sales_history_view_model.dart';
import 'sale_details_screen.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  bool _isTableView = false;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year · $hour:$minute $period';
  }

  String _rupees(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => SalesHistoryViewModel(
        context.read(),
      )..loadSalesHistory(),
      child: Builder(
        builder: (context) {
          final viewModel =
          context.watch<SalesHistoryViewModel>();

          return Scaffold(
            appBar: AppBar(
              // title: const Text('Sales History'),
              actions: [
                IconButton(
                  tooltip: _isTableView ? 'Card view' : 'Table view',
                  onPressed: () {
                    setState(() {
                      _isTableView = !_isTableView;
                    });
                  },
                  icon: Icon(
                    _isTableView ? Icons.grid_view : Icons.table_chart,
                  ),
                ),
                IconButton(
                  onPressed: viewModel.isLoading
                      ? null
                      : viewModel.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            body: _buildBody(context, viewModel),
          );
        },
      ),
    );
  }

  Widget _buildBody(
      BuildContext context,
      SalesHistoryViewModel viewModel,
      ) {
    if (viewModel.isLoading && viewModel.sales.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (viewModel.errorMessage != null &&
        viewModel.sales.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(viewModel.errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: viewModel.refresh,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (viewModel.sales.isEmpty) {
      return RefreshIndicator(
        onRefresh: viewModel.refresh,
        child: _isTableView
            ? _buildTableView(viewModel)
            : _buildCardView(context, viewModel),
      );
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: _isTableView
          ? _buildTableView(viewModel)
          : _buildCardView(context, viewModel),
    );
  }
  Widget _buildTableView(SalesHistoryViewModel viewModel) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Sale ID')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Patient')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Items')),
            DataColumn(label: Text('Total')),
          ],
          rows: viewModel.sales.map((sale) {
            return DataRow(
              cells: [
                DataCell(Text('#${sale.id}')),
                DataCell(Text(_formatDate(sale.dateTime))),
                DataCell(Text(sale.patientName)),
                DataCell(Text(sale.patientPhone)),
                DataCell(Text('${sale.items.length}')),
                DataCell(Text(_rupees(sale.totalPaise))),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
  Widget _buildCardView(
      BuildContext context,
      SalesHistoryViewModel viewModel,
      ) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: viewModel.sales.length,
      itemBuilder: (context, index) {
        final sale = viewModel.sales[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SaleDetailsScreen(sale: sale),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sale #${sale.id}',
                        style: Theme.of(context)
                            .textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _rupees(sale.totalPaise),
                        style: Theme.of(context)
                            .textTheme.titleMedium
                            ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    sale.patientName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text('Phone: ${sale.patientPhone}'),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(sale.dateTime),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.medication_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text('${sale.items.length} medicine item(s)'),
                      const Spacer(),
                      const Text(
                        'View details',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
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
