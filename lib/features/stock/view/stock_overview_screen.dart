
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/stock_overview_view_model.dart';
import 'receive_stock_screen.dart';
import '../../sales/views/sell_medicine_screen.dart';

class StockOverviewScreen extends StatelessWidget {
  const StockOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StockOverviewViewModel(
        context.read(),
        context.read(),
      )..loadStock(),
      child: const _StockOverviewContent(),
    );
  }
}

class _StockOverviewContent extends StatelessWidget {
  const _StockOverviewContent();

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StockOverviewViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Stock'),
           /* actions: [
              TextButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SellMedicineScreen(),
                    ),
                  );

                  if (result == true) {
                    viewModel.loadStock();
                  }
                },
                icon: const Icon(Icons.point_of_sale),
                label: const Text('Sell'),
              ),
            ],*/
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => const ReceiveStockScreen(),
                ),
              );

              if (result == true) {
                viewModel.loadStock();
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Receive Stock'),
          ),
          body: _buildBody(context, viewModel),
        );
      },
    );
  }

  Widget _buildBody(
      BuildContext context,
      StockOverviewViewModel viewModel,
      ) {
    if (viewModel.isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (viewModel.errorMessage != null) {
      return Center(
        child: Text(viewModel.errorMessage!),
      );
    }

    return Column(
      children: [
        _buildSummary(viewModel),

        Expanded(
          child: viewModel.stockItems.isEmpty
              ? const Center(
            child: Text('No stock available yet'),
          )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              16, 8, 16, 90,
            ),
            itemCount: viewModel.stockItems.length,
            itemBuilder: (context, index) {
              return _buildBatchCard(
                context,
                viewModel.stockItems[index],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(StockOverviewViewModel viewModel) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _summaryCard(
            'Total Strips',
            viewModel.totalStrips.toString(),
            Icons.inventory_2_outlined,
          ),
          const SizedBox(width: 10),
          _summaryCard(
            'Batches',
            viewModel.totalBatches.toString(),
            Icons.layers_outlined,
          ),
          const SizedBox(width: 10),
          _summaryCard(
            'Expiring Soon',
            viewModel.expiringSoonBatches.toString(),
            Icons.warning_amber_outlined,
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
      String title,
      String value,
      IconData icon,
      ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 12,
          ),
          child: Column(
            children: [
              Icon(icon, size: 20),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBatchCard(
      BuildContext context,
      StockItem item,
      ) {
    final theme = Theme.of(context);

    final status = item.isExpired
        ? 'Expired'
        : item.isExpiringSoon
        ? 'Expiring Soon'
        : 'Available';

    final statusColor = item.isExpired
        ? Colors.red
        : item.isExpiringSoon
        ? Colors.orange
        : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.medicine.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${item.batch.quantityStrips} strips',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            Text(
              item.medicine.company,
              style: theme.textTheme.bodySmall,
            ),

            const Divider(height: 24),

            _detailRow(
              context,
              'Batch number',
              item.batch.batchNumber,
            ),

            const SizedBox(height: 8),

            _detailRow(
              context,
              'Expiry date',
              _formatDate(item.batch.expiryDate),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  item.isExpired
                      ? Icons.error_outline
                      : Icons.check_circle_outline,
                  color: statusColor,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
      BuildContext context,
      String label,
      String value,
      ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
