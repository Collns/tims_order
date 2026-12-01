import 'package:material_ui/material_ui.dart';

import '../data/database_helper.dart';
import '../models/order_plan.dart';
import '../utils/dates.dart';
import '../widgets/order_plan_card.dart';
import 'plan_order_screen.dart';

/// Lets the user look up the order plan for a date, and lists all saved
/// order plans ordered by date (newest first).
class OrderPlansScreen extends StatefulWidget {
  const OrderPlansScreen({super.key});

  @override
  State<OrderPlansScreen> createState() => _OrderPlansScreenState();
}

class _OrderPlansScreenState extends State<OrderPlansScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<OrderPlan> _plans = [];
  bool _isLoading = true;
  String? _loadError;

  /// The date the user searched for (null until they search).
  DateTime? _queryDate;

  /// Result of the date search (null means "not found").
  OrderPlan? _queryResult;

  @override
  void initState() {
    super.initState();
    _refresh();
    // Reload when a plan is saved, edited or deleted from another tab.
    _db.changes.addListener(_refresh);
  }

  @override
  void dispose() {
    _db.changes.removeListener(_refresh);
    super.dispose();
  }

  /// Reloads the list of plans and re-runs the current date search, if any.
  Future<void> _refresh() async {
    try {
      final plans = await _db.getOrderPlans();
      final queryDate = _queryDate;
      final queryResult = queryDate == null
          ? null
          : await _db.getOrderPlanByDate(toDbDate(queryDate));
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _queryResult = queryResult;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load order plans: $error';
      });
    }
  }

  /// Asks for a date and looks up the order plan saved for it.
  Future<void> _searchByDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _queryDate ?? DateUtils.dateOnly(DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Find order plan for',
    );
    if (picked == null) return;

    final result = await _db.getOrderPlanByDate(toDbDate(picked));
    if (!mounted) return;
    setState(() {
      _queryDate = picked;
      _queryResult = result;
    });
  }

  /// Opens [plan] in the edit page and shows a message if it was updated.
  Future<void> _editPlan(OrderPlan plan) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PlanOrderScreen(plan: plan)),
    );
    if (updated == true && mounted) {
      _showMessage('Order plan updated.');
    }
  }

  /// Asks for confirmation, then deletes [plan] and its items.
  Future<void> _deletePlan(OrderPlan plan) async {
    final dateText = MaterialLocalizations.of(
      context,
    ).formatFullDate(fromDbDate(plan.date));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete order plan?'),
        content: Text('Delete the order plan for $dateText?'),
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

    try {
      await _db.deleteOrderPlan(plan.id!);
      if (mounted) _showMessage('Order plan for $dateText deleted.');
    } catch (error) {
      if (mounted) _showMessage('Could not delete order plan: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearSearch() {
    setState(() {
      _queryDate = null;
      _queryResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(child: Text(_loadError!));
    }

    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _searchByDate,
                    icon: const Icon(Icons.search),
                    label: const Text('Find plan by date'),
                  ),
                ),
                if (_queryDate != null)
                  IconButton(
                    tooltip: 'Clear search',
                    onPressed: _clearSearch,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          if (_queryDate != null) _buildQueryResult(theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'All order plans (${_plans.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (_plans.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No order plans yet. Save one in Plan Order.'),
              ),
            )
          else
            for (final plan in _plans)
              OrderPlanCard(
                key: ValueKey('plan-${plan.id}'),
                plan: plan,
                onEdit: () => _editPlan(plan),
                onDelete: () => _deletePlan(plan),
              ),
        ],
      ),
    );
  }

  /// Shows the plan found for the searched date, or a "not found" message.
  Widget _buildQueryResult(ThemeData theme) {
    final dateText = MaterialLocalizations.of(
      context,
    ).formatFullDate(_queryDate!);
    final result = _queryResult;

    if (result == null) {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        color: theme.colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.search_off),
          title: const Text('No order plan found'),
          subtitle: Text('Nothing is saved for $dateText.'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text('Plan found for $dateText', style: theme.textTheme.titleSmall),
        ),
        OrderPlanCard(
          key: ValueKey('query-${result.id}'),
          plan: result,
          initiallyExpanded: true,
          onEdit: () => _editPlan(result),
          onDelete: () => _deletePlan(result),
        ),
      ],
    );
  }
}
