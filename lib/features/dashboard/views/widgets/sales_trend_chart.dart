
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/dashboard_view_model.dart';

class SalesTrendChart extends StatelessWidget {
  const SalesTrendChart({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();
    final points = viewModel.salesTrend;

    final maxValue = points.fold<int>(
      0, (previous, point) =>
          math.max(previous, point.amountPaise),
    );

    final chartMax = maxValue == 0 ? 100 : maxValue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sales Analytics',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            SegmentedButton<DashboardPeriod>(
              segments: const [
                ButtonSegment(
                  value: DashboardPeriod.week,
                  label: Text('Week'),
                ),
                ButtonSegment(
                  value: DashboardPeriod.month,
                  label: Text('Month'),
                ),
                ButtonSegment(
                  value: DashboardPeriod.year,
                  label: Text('Year'),
                ),
              ],
              selected: {viewModel.selectedPeriod},
              onSelectionChanged: (selection) {
                viewModel.changePeriod(selection.first);
              },
            ),

            const SizedBox(height: 20),

            if (viewModel.isTrendLoading)
              const SizedBox(
                height: 180,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (points.isEmpty)
              const SizedBox(
                height: 180,
                child: Center(child: Text('No sales data available')),
              )
            else
              Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scrollable =
                            points.length > 12;

                        final contentWidth = scrollable
                            ? points.length * 34.0
                            : constraints.maxWidth;

                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: contentWidth,
                            child: Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.end,
                              children: points.map((point) {
                                final height = point.amountPaise /
                                    chartMax * 125.0;

                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets
                                        .symmetric(horizontal: 3),
                                    child: Column(
                                      mainAxisAlignment:
                                      MainAxisAlignment.end,
                                      children: [
                                        Container(
                                          height: math.max(
                                            3.0,
                                            height,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            borderRadius:
                                            BorderRadius.circular(5),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          point.label,
                                          style: const TextStyle(
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Total: ${_formatCurrency(points.fold<int>(0, (sum, point) => sum + point.amountPaise))}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(int paise) {
    return '₹${(paise / 100).toStringAsFixed(2)}';
  }
}
