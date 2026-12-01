import 'package:material_ui/material_ui.dart';

import '../data/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';
import '../utils/dates.dart';
import '../utils/money.dart';

/// Lets the user enter a target cost, pick a date and select food items.
/// An item can only be selected if the total stays at or under the target.
/// The selection is then saved as an order plan for that date.
class PlanOrderScreen extends StatefulWidget {
  const PlanOrderScreen({super.key});

  @override
  State<PlanOrderScreen> createState() => _PlanOrderScreenState();
}

class _PlanOrderScreenState extends State<PlanOrderScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final TextEditingController _targetController = TextEditingController();

  List<FoodItem> _foodItems = [];
  final Set<int> _selectedIds = {};
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
    // Reload the menu when items are added/edited/deleted in another tab.
    _db.changes.addListener(_loadFoodItems);
  }

  @override
  void dispose() {
    _db.changes.removeListener(_loadFoodItems);
    _targetController.dispose();
    super.dispose();
  }

  /// Target cost typed by the user, in cents (null if empty or invalid).
  int? get _targetCents => parseDollarsToCents(_targetController.text);

  List<FoodItem> get _selectedItems =>
      _foodItems.where((item) => _selectedIds.contains(item.id)).toList();

  int get _totalCents =>
      _selectedItems.fold(0, (sum, item) => sum + item.priceCents);

  /// Loads the menu and drops any selected items that no longer exist.
  Future<void> _loadFoodItems() async {
    try {
      final items = await _db.getFoodItems();
      if (!mounted) return;
      setState(() {
        _foodItems = items;
        _isLoading = false;
        _loadError = null;
        final existingIds = items.map((item) => item.id).toSet();
        _selectedIds.removeWhere((id) => !existingIds.contains(id));
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load menu: $error';
      });
    }
  }

  /// Selects or unselects [item]. Selecting is blocked (with a message) if
  /// there is no target cost yet or if the item would push the total over it.
  void _toggleItem(FoodItem item, bool select) {
    if (!select) {
      setState(() => _selectedIds.remove(item.id));
      return;
    }

    final target = _targetCents;
    if (target == null || target == 0) {
      _showMessage('Enter a target cost first.');
      return;
    }

    final newTotal = _totalCents + item.priceCents;
    if (newTotal > target) {
      _showMessage(
        "Can't add ${item.name}: total would be ${formatCents(newTotal)}, "
        'which is over your ${formatCents(target)} target.',
      );
      return;
    }

    setState(() => _selectedIds.add(item.id!));
  }

  /// Opens the date picker and stores the chosen date.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  /// Validates the selection and saves it as the order plan for the date.
  /// Asks before replacing a plan that already exists for that date.
  Future<void> _saveOrderPlan() async {
    final target = _targetCents;
    if (target == null || target == 0) {
      _showMessage('Enter a valid target cost, e.g. 15 or 15.50.');
      return;
    }
    if (_selectedIds.isEmpty) {
      _showMessage('Select at least one food item.');
      return;
    }
    if (_totalCents > target) {
      _showMessage('The total is over the target. Remove an item first.');
      return;
    }

    final date = toDbDate(_selectedDate);
    final existingPlan = await _db.getOrderPlanByDate(date);
    if (!mounted) return;
    if (existingPlan != null) {
      final replace = await _confirmReplace();
      if (replace != true || !mounted) return;
    }

    setState(() => _isSaving = true);
    try {
      await _db.saveOrderPlan(
        OrderPlan(
          date: date,
          targetCents: target,
          items: _selectedItems.map(OrderPlanItem.fromFoodItem).toList(),
        ),
      );
      if (!mounted) return;
      setState(() => _selectedIds.clear());
      _showMessage('Order plan saved for ${_formatDate(_selectedDate)}.');
    } catch (error) {
      if (mounted) _showMessage('Could not save order plan: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Asks whether to overwrite the existing plan for the selected date.
  Future<bool?> _confirmReplace() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace order plan?'),
        content: Text(
          'There is already an order plan for '
          '${_formatDate(_selectedDate)}. Do you want to replace it?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(child: Text(_loadError!));
    }

    final target = _targetCents;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _targetController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Target cost per day',
                    prefixText: '\$ ',
                    border: const OutlineInputBorder(),
                    errorText:
                        _targetController.text.isNotEmpty && target == null
                        ? 'Enter an amount like 15.50'
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(_formatDate(_selectedDate)),
              ),
            ],
          ),
        ),
        _TotalSummary(totalCents: _totalCents, targetCents: target),
        Expanded(
          child: ListView.builder(
            itemCount: _foodItems.length,
            itemBuilder: (context, index) {
              final item = _foodItems[index];
              final isSelected = _selectedIds.contains(item.id);
              // Grey out items that no longer fit in the remaining budget.
              final wouldGoOver =
                  !isSelected &&
                  target != null &&
                  _totalCents + item.priceCents > target;
              return CheckboxListTile(
                value: isSelected,
                onChanged: (checked) => _toggleItem(item, checked ?? false),
                title: Text(
                  item.name,
                  style: wouldGoOver
                      ? TextStyle(color: Theme.of(context).disabledColor)
                      : null,
                ),
                subtitle: Text(
                  '${item.category} · ${formatCents(item.priceCents)}'
                  '${wouldGoOver ? ' · over budget' : ''}',
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveOrderPlan,
                icon: const Icon(Icons.save),
                label: Text(_isSaving ? 'Saving...' : 'Save order plan'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows the running total against the target, with a progress bar.
class _TotalSummary extends StatelessWidget {
  const _TotalSummary({required this.totalCents, required this.targetCents});

  final int totalCents;
  final int? targetCents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = targetCents ?? 0;
    final hasTarget = target > 0;
    final isOver = hasTarget && totalCents > target;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasTarget
                  ? 'Total: ${formatCents(totalCents)} of ${formatCents(target)}'
                  : 'Total: ${formatCents(totalCents)} (no target set)',
              style: theme.textTheme.titleMedium,
            ),
            if (hasTarget) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (totalCents / target).clamp(0.0, 1.0),
              ),
              const SizedBox(height: 4),
              Text(
                isOver
                    ? 'Over target by ${formatCents(totalCents - target)}'
                    : 'Remaining: ${formatCents(target - totalCents)}',
                style: TextStyle(
                  color: isOver ? theme.colorScheme.error : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
