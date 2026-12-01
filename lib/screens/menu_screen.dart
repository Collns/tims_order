import 'package:material_ui/material_ui.dart';

import '../data/database_helper.dart';
import '../models/food_item.dart';
import '../utils/money.dart';

/// Shows every food item from the database with its cost, grouped by category.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<FoodItem>> _foodItemsFuture;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
  }

  /// Starts (or restarts) loading the menu from the database.
  void _loadFoodItems() {
    _foodItemsFuture = DatabaseHelper.instance.getFoodItems();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FoodItem>>(
      future: _foodItemsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Could not load menu: ${snapshot.error}'));
        }

        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return const Center(child: Text('No menu items yet'));
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(_loadFoodItems);
            await _foodItemsFuture;
          },
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              // Show a header above the first item of each category.
              final isNewCategory =
                  index == 0 || items[index - 1].category != item.category;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isNewCategory) _CategoryHeader(item.category),
                  _FoodItemTile(item),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Section title shown above each group of items (e.g. "Drinks").
class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader(this.category);

  final String category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        category,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// One row in the menu: item name on the left, price on the right.
class _FoodItemTile extends StatelessWidget {
  const _FoodItemTile(this.item);

  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        title: Text(item.name),
        trailing: Text(
          formatCents(item.priceCents),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
