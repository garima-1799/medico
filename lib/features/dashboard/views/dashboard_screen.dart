
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'widgets/sales_trend_chart.dart';
import '../../../data/repositories/dashboard_repository.dart';
import '../../../models/dashboard_summary.dart';
import '../view_models/dashboard_view_model.dart';
import 'widgets/sales_purchase_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => DashboardViewModel(
        context.read<DashboardRepository>(),
      )..loadDashboard(),
      child: const _DashboardContent(),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();
    final summary = viewModel.summary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: viewModel.refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(context, viewModel, summary),
    );
  }

  Widget _buildBody(
      BuildContext context,
      DashboardViewModel viewModel,
      DashboardSummary? summary,
      ) {
    if (viewModel.isLoading && summary == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage != null && summary == null) {
      return _ErrorView(
        message: viewModel.errorMessage!,
        onRetry: viewModel.refresh,
      );
    }

    if (summary == null) {
      return const Center(child: Text('No dashboard data available.'));
    }

    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Business Overview'),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _SummaryCard(
                title: "Today's Sales",
                value: _formatCurrency(summary.todaySalesPaise),
                icon: Icons.currency_rupee,
                color: Colors.green,
              ),
              _SummaryCard(
                title: 'Bills Today',
                value: '${summary.todayBillCount}',
                icon: Icons.receipt_long,
                color: Colors.blue,
              ),
              _SummaryCard(
                title: 'Total Medicines',
                value: '${summary.totalMedicineCount}',
                icon: Icons.medication_outlined,
                color: Colors.deepPurple,
              ),
              _SummaryCard(
                title: 'Available Stock',
                value: '${summary.totalStockStrips} strips',
                icon: Icons.inventory_2_outlined,
                color: Colors.orange,
              ),
            ],
          ),

          const SizedBox(height: 24),
          const SalesTrendChart(),

          const SizedBox(height: 24),
          const SalesPurchaseChart(),

         /* const SizedBox(height: 24),
          _sectionTitle('Low Stock Medicines'),

          const SizedBox(height: 10),
          if (summary.lowStockMedicines.isEmpty)
            const _EmptyMessage(message: 'No low-stock medicines.')
          else
            ...summary.lowStockMedicines.map(
                  (medicine) => _LowStockTile(medicine: medicine),
            ),
*/
          const SizedBox(height: 24),
          _sectionTitle('Expiring Within 30 Days'),
          const SizedBox(height: 10),
          if (summary.expiringBatches.isEmpty)
            const _EmptyMessage(message: 'No batches expiring soon.')
          else
            ...summary.expiringBatches.map(
                  (batch) => _ExpiryTile(
                batch: batch,
                expired: false,
              ),
            ),

          const SizedBox(height: 24),
          _sectionTitle('Expired Stock'),
          const SizedBox(height: 10),
          if (summary.expiredBatches.isEmpty)
            const _EmptyMessage(message: 'No expired stock.')
          else
            ...summary.expiredBatches.map(
                  (batch) => _ExpiryTile(
                batch: batch,
                expired: true,
              ),
            ),

          const SizedBox(height: 24),
          const Text(
            'Dashboard data is based on your local inventory and sales records.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  String _formatCurrency(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 27),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/*class _LowStockTile extends StatelessWidget {
  const _LowStockTile({required this.medicine});

  final MedicineStockAlert medicine;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFF0D9),
          child: Icon(Icons.warning_amber, color: Colors.orange),
        ),
        title: Text(medicine.name),
        subtitle: Text(
          '${medicine.company} • Minimum: ${medicine.lowStockLevel}',
        ),
        trailing: Text(
          '${medicine.quantity} strips',
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}*/

class _ExpiryTile extends StatelessWidget {
  const _ExpiryTile({
    required this.batch,
    required this.expired,
  });

  final ExpiryBatchAlert batch;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final date = batch.expiryDate;
    final formattedDate =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: expired
              ? Colors.red.shade50
              : Colors.orange.shade50,
          child: Icon(
            Icons.calendar_month,
            color: expired ? Colors.red : Colors.orange,
          ),
        ),
        title: Text(batch.medicineName),
        subtitle: Text(
          'Batch: ${batch.batchNumber} • Expiry: $formattedDate',
        ),
        trailing: Text(
          '${batch.quantity} strips',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: expired ? Colors.red : Colors.orange,
          ),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.green),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
