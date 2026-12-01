import 'package:material_ui/material_ui.dart';

import '../data/database_helper.dart';
import '../models/food_item.dart';
import '../utils/money.dart';
import '../widgets/food_item_form_dialog.dart';

/// Shows every food item from the database with its cost, grouped by category.
/// Items can be added (+ button), edited (tap) and deleted (bin icon).
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  late Future<List<FoodItem>> _foodItemsFuture;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
    // Reload whenever the database changes (including our own edits).
    _db.changes.addListener(_onDatabaseChanged);
  }

  @override
  void dispose() {
    _db.changes.removeListener(_onDatabaseChanged);
    super.dispose();
  }

  void _onDatabaseChanged() => setState(_loadFoodItems);

  /// Starts (or restarts) loading the menu from the database.
  void _loadFoodItems() {
    _foodItemsFuture = _db.getFoodItems();
  }

  /// Opens the form to add a new item and saves it if the user taps Save.
  Future<void> _addItem() async {
    final newItem = await showDialog<FoodItem>(
      context: context,
      builder: (_) => const FoodItemFormDialog(),
    );
    if (newItem == null) return;

    await _runAndReport(
      () => _db.insertFoodItem(newItem),
      '${newItem.name} added to the menu.',
    );
  }

  /// Opens the form pre-filled with [item] and saves the changes.
  Future<void> _editItem(FoodItem item) async {
    final updated = await showDialog<FoodItem>(
      context: context,
      builder: (_) => FoodItemFormDialog(item: item),
    );
    if (updated == null) return;

    await _runAndReport(
      () => _db.updateFoodItem(updated),
      '${updated.name} updated.',
    );
  }

  /// Asks for confirmation, then deletes [item] from the menu.
  Future<void> _deleteItem(FoodItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete menu item?'),
        content: Text(
          'Delete "${item.name}" from the menu? '
          'Order plans that already include it will keep it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _runAndReport(
      () => _db.deleteFoodItem(item.id!),
      '${item.name} deleted.',
    );
  }

  /// Runs a database [action] and shows [successMessage] or the error.
  Future<void> _runAndReport(
    Future<Object?> Function() action,
    String successMessage,
  ) async {
    String message;
    try {
      await action();
      message = successMessage;
    } catch (error) {
      message = 'Something went wrong: $error';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: FutureBuilder<List<FoodItem>>(
        future: _foodItemsFuture,
        builder: (context, snapshot) {
          // FutureBuilder keeps the previous data while reloading, so only
          // show the spinner on the very first load.
          if (!snapshot.hasData && !snapshot.hasError) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load menu: ${snapshot.error}'),
            );
          }

          final items = snapshot.data!;
          if (items.isEmpty) {
            return const Center(child: Text('No menu items yet'));
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(_loadFoodItems);
              await _foodItemsFuture;
            },
            child: ListView.builder(
              // Extra bottom space so the last item isn't hidden by the button.
              padding: const EdgeInsets.only(bottom: 88),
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
                    _FoodItemTile(
                      item: item,
                      onTap: () => _editItem(item),
                      onDelete: () => _deleteItem(item),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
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

/// One row in the menu: name, price, and a delete button. Tap to edit.
class _FoodItemTile extends StatelessWidget {
  const _FoodItemTile({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final FoodItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        title: Text(item.name),
        subtitle: Text(formatCents(item.priceCents)),
        onTap: onTap,
        trailing: IconButton(
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
