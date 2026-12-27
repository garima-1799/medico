
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/dashboard_view_model.dart';

class SalesPurchaseChart extends StatelessWidget {
  const SalesPurchaseChart({super.key});

  static const _salesColor = Colors.green;
  static const _purchaseColor = Colors.orange;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();

    final sales = viewModel.salesTrend;
    final purchases = viewModel.purchaseTrend;

    final count = math.min(sales.length, purchases.length);

    final maxValue = [
      ...sales.map((point) => point.amountPaise),
      ...purchases.map((point) => point.amountPaise),
    ].fold<int>(0, (max, value) => math.max(max, value));

    final chartMax = maxValue == 0 ? 100 : maxValue;

    final totalSales = sales.fold<int>(
      0,
          (sum, point) => sum + point.amountPaise,
    );

    final totalPurchases = purchases.fold<int>(
      0,
          (sum, point) => sum + point.amountPaise,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sales vs Purchases',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            Text(
              'Compare your sales revenue with stock purchase costs.',
              style: Theme.of(context).textTheme.bodySmall,
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                _legend(_salesColor, 'Sales'),
                const SizedBox(width: 20),
                _legend(_purchaseColor, 'Purchases'),
              ],
            ),

            const SizedBox(height: 20),

            if (viewModel.isTrendLoading)
              const SizedBox(
                height: 180,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (count == 0)
              const SizedBox(
                height: 180,
                child: Center(
                  child: Text('No transaction data available.'),
                ),
              )
            else
              SizedBox(
                height: 190,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scrollable = count > 12;

                    final itemWidth = scrollable
                        ? 42.0
                        : constraints.maxWidth / count;

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: itemWidth * count,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(count, (index) {
                            final salesValue =
                                sales[index].amountPaise;

                            final purchaseValue =
                                purchases[index].amountPaise;

                            final salesHeight =
                                salesValue / chartMax * 125;

                            final purchaseHeight =
                                purchaseValue / chartMax * 125;

                            return SizedBox(
                              width: itemWidth,
                              child: Column(
                                mainAxisAlignment:
                                MainAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        _bar(
                                          salesHeight,
                                          _salesColor,
                                        ),
                                        const SizedBox(width: 3),
                                        _bar(
                                          purchaseHeight,
                                          _purchaseColor,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    sales[index].label,
                                    style: const TextStyle(
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
              ),

            const Divider(height: 28),

            _totalRow('Total Sales', totalSales, _salesColor),
            const SizedBox(height: 10),
            _totalRow(
              'Total Purchases',
              totalPurchases,
              _purchaseColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(double height, Color color) {
    return Container(
      width: 10,
      height: math.max(3.0, height),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(4),
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }

  Widget _totalRow(String label, int paise, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
        Text(
          _formatCurrency(paise),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _formatCurrency(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }
}
