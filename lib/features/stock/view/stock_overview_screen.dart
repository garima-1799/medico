import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../view_models/stock_overview_view_model.dart';
import 'receive_stock_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    return Consumer<StockOverviewViewModel>(
      builder: (context, viewModel, child) {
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

        final items = viewModel.stockItems;

        final totalStrips = items.fold<int>(
          0,
              (total, item) => total + item.totalQuantity,
        );

        final lowStockCount =
            items.where((item) => item.isLowStock).length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Stock Overview'),
          ),
          body: Column(
            children: [
              _buildSummary(
                totalStrips,
                items.length,
                lowStockCount,
              ),

              Expanded(
                child: items.isEmpty
                    ? const Center(
                  child: Text('No medicines available'),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];

                    return _buildStockCard(item);
                  },
                ),
              ),
            ],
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
        );
      },
    );
  }

  Widget _buildSummary(
      int totalStrips,
      int medicineCount,
      int lowStockCount,
      ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _summaryCard(
            'Total Strips',
            totalStrips.toString(),
            Icons.inventory_2_outlined,
          ),
          const SizedBox(width: 10),
          _summaryCard(
            'Medicines',
            medicineCount.toString(),
            Icons.medication_outlined,
          ),
          const SizedBox(width: 10),
          _summaryCard(
            'Low Stock',
            lowStockCount.toString(),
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
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon),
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
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStockCard(StockItem item) {
    final isLowStock = item.isLowStock;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          item.medicine.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.medicine.company),
              const SizedBox(height: 6),
              Text('${item.batchCount} batches'),
              const SizedBox(height: 8),
              Text(
                isLowStock ? 'Low Stock' : 'In Stock',
                style: TextStyle(
                  color: isLowStock ? Colors.red : Colors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.totalQuantity.toString(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Strips'),
          ],
        ),
      ),
    );
  }
}