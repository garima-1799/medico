import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/batch_repository.dart';
import '../../../models/medicine.dart';
import '../../../models/medicine_batch.dart';

class MedicineDetailsScreen extends StatelessWidget {
  const MedicineDetailsScreen({
    super.key,
    required this.medicine,
  });

  final Medicine medicine;

  String _formatDate(DateTime date) {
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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatPrice(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (medicine.id == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Medicine Details')),
        body: const Center(
          child: Text('Invalid medicine record.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine Details'),
      ),
      body: FutureBuilder<List<MedicineBatch>>(
        future: context.read<BatchRepository>().getBatches(medicine.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load batch details.'),
            );
          }

          final batches = snapshot.data ?? [];

          final totalQuantity = batches.fold<int>(
            0,
            (total, batch) => total + batch.quantityStrips,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Medicine summary
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medicine.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${medicine.company} · ${medicine.category}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Default Price Details',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _detailRow(
                          context,
                          'Purchase Price',
                          _formatPrice(medicine.purchasePricePaise),
                        ),
                        const SizedBox(height: 8),
                        _detailRow(
                          context,
                          'Selling Price',
                          _formatPrice(medicine.sellingPricePaise),
                        ),
                        const Divider(height: 28),
                        Text(
                          'Total Available Quantity',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalQuantity strips',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        Text(
                          '${batches.length} ${batches.length == 1 ? 'batch' : 'batches'}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Batch Details',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (batches.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 40,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(height: 12),
                            const Text('No batches available'),
                            const SizedBox(height: 4),
                            Text(
                              'Receive stock to see batch details here.',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  ...batches.map((batch) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 1,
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Batch ${batch.batchNumber}',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${batch.quantityStrips} strips',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            _detailRow(
                              context,
                              'Expiry date',
                              _formatDate(batch.expiryDate),
                            ),
                            const SizedBox(height: 10),
                            _detailRow(
                              context,
                              'Quantity',
                              '${batch.quantityStrips} strips',
                            ),
                            const SizedBox(height: 10),
                            _detailRow(
                              context,
                              'Purchase price',
                              _formatPrice(batch.buyPricePaise),
                            ),
                            const SizedBox(height: 10),
                            _detailRow(
                              context,
                              'Selling price / MRP',
                              _formatPrice(batch.sellPricePaise),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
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
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.secondary,
              ),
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
