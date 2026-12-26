
import 'package:flutter/material.dart';

import '../../../models/sale_history.dart';

class SaleDetailsScreen extends StatelessWidget {
  const SaleDetailsScreen({
    super.key,
    required this.sale,
  });

  final SaleHistory sale;

  String _rupees(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/${date.year} · $hour:$minute $period';
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Sale #${sale.id}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Sale information'),
                  _infoRow('Sale ID', '#${sale.id}'),
                  _infoRow(
                    'Date',
                    _formatDate(sale.dateTime),
                  ),
                  _infoRow(
                    'Total amount',
                    _rupees(sale.totalPaise),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Patient details'),
                  _infoRow('Patient ID', '${sale.patientId}'),
                  _infoRow('Name', sale.patientName),
                  _infoRow('Age', '${sale.patientAge} years'),
                  _infoRow('Phone', sale.patientPhone),
                  _infoRow(
                    'Address',
                    sale.patientAddress?.isNotEmpty == true
                        ? sale.patientAddress!
                        : 'Not provided',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Medicines purchased',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          ...sale.items.map((item) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.medicineName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Company: ${item.company}'),
                    Text('Batch: ${item.batchNumber}'),
                    const Divider(height: 20),
                    _infoRow(
                      'Quantity',
                      '${item.quantityStrips} strips',
                    ),
                    _infoRow(
                      'Unit price',
                      _rupees(item.unitPricePaise),
                    ),
                    _infoRow(
                      'Subtotal',
                      _rupees(item.totalPaise),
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
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Grand Total',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    _rupees(sale.totalPaise),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
