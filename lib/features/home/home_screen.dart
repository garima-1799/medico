import 'package:flutter/material.dart';
import '../medicines/views/medicine_list_screen.dart';
import '../stock/view/receive_stock_screen.dart';
import '../stock/view/stock_overview_screen.dart';
import '../sales/views/sell_medicine_screen.dart';
import '../sales/views/sales_history_screen.dart';
import '../dashboard/views/dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  static const _screens = <Widget>[
    MedicineListScreen(),
    SellMedicineScreen(),
    // StockOverviewScreen(),
    DashboardScreen(),
    SalesHistoryScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            label: 'Medicines',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale),
            label: 'Sell',
          ),
          /*NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Stock',
          ),*/
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('Coming soon')),
    );
  }
}
class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock'),
      ),
      body: Center(
        child: FilledButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ReceiveStockScreen(),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Receive Stock'),
        ),
      ),
    );
  }
}