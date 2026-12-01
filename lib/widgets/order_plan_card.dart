import 'package:material_ui/material_ui.dart';

import '../models/order_plan.dart';
import '../utils/dates.dart';
import '../utils/money.dart';

/// Card that shows one order plan: its date, total vs. target, and items.
/// Tap the card to expand or collapse the item list. When expanded, it shows
/// Edit and Delete buttons if [onEdit] / [onDelete] are given.
class OrderPlanCard extends StatelessWidget {
  const OrderPlanCard({
    super.key,
    required this.plan,
    this.initiallyExpanded = false,
    this.onEdit,
    this.onDelete,
  });

  final OrderPlan plan;
  final bool initiallyExpanded;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final itemCount = plan.items.length;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: const Icon(Icons.receipt_long),
        title: Text(localizations.formatFullDate(fromDbDate(plan.date))),
        subtitle: Text(
          '${formatCents(plan.totalCents)} of ${formatCents(plan.targetCents)}'
          ' · $itemCount item${itemCount == 1 ? '' : 's'}',
        ),
        children: [
          for (final item in plan.items)
            ListTile(
              dense: true,
              title: Text(item.itemName),
              trailing: Text(formatCents(item.priceCents)),
            ),
          if (onEdit != null || onDelete != null)
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                if (onDelete != null)
                  TextButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
