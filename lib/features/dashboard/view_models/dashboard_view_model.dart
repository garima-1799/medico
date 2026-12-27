
import 'package:flutter/material.dart';

import '../../../data/repositories/dashboard_repository.dart';
import '../../../models/dashboard_summary.dart';
import '../../../models/sales_trend.dart';

enum DashboardPeriod {
  week,
  month,
  year,
}

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this._repository);

  final DashboardRepository _repository;

  DashboardSummary? _summary;
  List<SalesTrendPoint> _salesTrend = [];

  DashboardPeriod _selectedPeriod = DashboardPeriod.week;

  bool _isLoading = false;
  bool _isTrendLoading = false;
  String? _errorMessage;

  DashboardSummary? get summary => _summary;
  List<SalesTrendPoint> get salesTrend => _salesTrend;

  DashboardPeriod get selectedPeriod => _selectedPeriod;

  bool get isLoading => _isLoading;
  bool get isTrendLoading => _isTrendLoading;

  String? get errorMessage => _errorMessage;

  List<SalesTrendPoint> _purchaseTrend = [];
  List<SalesTrendPoint> get purchaseTrend => _purchaseTrend;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _repository.getDashboardSummary();
      await loadSalesTrend(notify: false);
    } catch (e) {
      _errorMessage = 'Unable to load dashboard: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> changePeriod(DashboardPeriod period) async {
    if (_selectedPeriod == period) return;

    _selectedPeriod = period;
    await loadSalesTrend();
  }


  Future<void> loadSalesTrend({bool notify = true}) async {
    _isTrendLoading = true;
    if (notify) notifyListeners();

    try {
      final now = DateTime.now();

      late DateTime start;
      late DateTime end;

      switch (_selectedPeriod) {
        case DashboardPeriod.week:
          final monday = now.subtract(
            Duration(days: now.weekday - 1),
          );
          start = DateTime(monday.year, monday.month, monday.day);
          end = start.add(const Duration(days: 7));

        case DashboardPeriod.month:
          start = DateTime(now.year, now.month, 1);
          end = DateTime(now.year, now.month + 1, 1);

        case DashboardPeriod.year:
          start = DateTime(now.year, 1, 1);
          end = DateTime(now.year + 1, 1, 1);
      }

      final results = await Future.wait([
        _repository.getSalesByDate(start: start, end: end),
        _repository.getPurchasesByDate(start: start, end: end),
      ]);

      _salesTrend = _buildTrendPoints(
        results[0],
        start,
        end,
      );

      _purchaseTrend = _buildTrendPoints(
        results[1],
        start,
        end,
      );
    } catch (e) {
      _errorMessage = 'Unable to load analytics: $e';
    } finally {
      _isTrendLoading = false;
      notifyListeners();
    }
  }

  List<SalesTrendPoint> _buildTrendPoints(
      Map<String, int> data,
      DateTime start,
      DateTime end,
      ) {
    final points = <SalesTrendPoint>[];

    for (
    var date = start;
    date.isBefore(end);
    date = _nextDate(date)
    ) {
      late String label;
      var amount = 0;

      if (_selectedPeriod == DashboardPeriod.year) {
        label = _monthLabel(date.month);

        final prefix =
            '${date.year}-${date.month.toString().padLeft(2, '0')}';

        for (final entry in data.entries) {
          if (entry.key.startsWith(prefix)) {
            amount += entry.value;
          }
        }
      } else {
        final key = _dateKey(date);

        amount = data[key] ?? 0;

        label = _selectedPeriod == DashboardPeriod.week
            ? _weekdayLabel(date.weekday)
            : date.day.toString();
      }

      points.add(
        SalesTrendPoint(
          label: label,
          amountPaise: amount,
        ),
      );
    }

    return points;
  }

  Future<void> refresh() => loadDashboard();

  DateTime _nextDate(DateTime date) {
    if (_selectedPeriod == DashboardPeriod.year) {
      return DateTime(date.year, date.month + 1, 1);
    }

    return date.add(const Duration(days: 1));
  }

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  String _weekdayLabel(int weekday) {
    return const [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
    ][weekday - 1];
  }

  String _monthLabel(int month) {
    return const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][month - 1];
  }
}
