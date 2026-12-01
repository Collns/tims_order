import 'package:material_ui/material_ui.dart';

import '../data/seed_data.dart';
import '../models/food_item.dart';
import '../utils/money.dart';

/// Dialog with a form to add a new menu item or edit an existing one.
///
/// Pops with the new/updated FoodItem when the user taps Save, or with null
/// when they cancel. It does not touch the database itself.
class FoodItemFormDialog extends StatefulWidget {
  const FoodItemFormDialog({super.key, this.item});

  /// The item to edit, or null to add a new item.
  final FoodItem? item;

  @override
  State<FoodItemFormDialog> createState() => _FoodItemFormDialogState();
}

class _FoodItemFormDialogState extends State<FoodItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late String _category;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    // Show the price without the "$" so it can be edited directly.
    _priceController = TextEditingController(
      text: item == null ? '' : formatCents(item.priceCents).substring(1),
    );
    _category = item?.category ?? menuCategories.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// Validates the form and returns the item to the caller.
  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final priceCents = parseDollarsToCents(_priceController.text)!;
    final existing = widget.item;
    final result = existing == null
        ? FoodItem(name: name, category: _category, priceCents: priceCents)
        : existing.copyWith(
            name: name,
            category: _category,
            priceCents: priceCents,
          );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    // Keep a custom category (one not in the default list) selectable.
    final categories = {...menuCategories, _category}.toList();

    return AlertDialog(
      title: Text(_isEditing ? 'Edit menu item' : 'Add menu item'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                textCapitalization: TextCapitalization.words,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a name'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Price',
                  prefixText: '\$ ',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final cents = parseDollarsToCents(value ?? '');
                  if (cents == null) return 'Enter a price like 2.49';
                  if (cents == 0) return 'Price must be more than 0';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
