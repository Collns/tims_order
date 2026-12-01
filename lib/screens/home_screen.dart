import 'package:material_ui/material_ui.dart';

import '../app.dart';
import 'menu_screen.dart';
import 'order_plans_screen.dart';
import 'plan_order_screen.dart';

/// Main screen with a bottom navigation bar that switches between the
/// Menu, Plan Order and Order Plans tabs.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  static const List<Widget> _tabs = [
    MenuScreen(),
    PlanOrderScreen(),
    OrderPlansScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.coffee),
            SizedBox(width: 8),
            Text(TimsOrderApp.appName),
          ],
        ),
      ),
      // IndexedStack keeps each tab's state when switching tabs.
      body: IndexedStack(index: _selectedTab, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_shopping_cart_outlined),
            selectedIcon: Icon(Icons.add_shopping_cart),
            label: 'Plan Order',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Order Plans',
          ),
        ],
      ),
    );
  }
}
