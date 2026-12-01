import 'food_item.dart';

/// One food item inside a saved order plan (a row in `order_plan_items`).
///
/// The name and price are copied from the menu at save time, so the plan
/// still shows what was ordered even if the menu item changes later.
class OrderPlanItem {
  final int? id;
  final int? foodItemId;
  final String itemName;
  final int priceCents;

  const OrderPlanItem({
    this.id,
    this.foodItemId,
    required this.itemName,
    required this.priceCents,
  });

  /// Creates a plan item from a menu item the user selected.
  factory OrderPlanItem.fromFoodItem(FoodItem item) {
    return OrderPlanItem(
      foodItemId: item.id,
      itemName: item.name,
      priceCents: item.priceCents,
    );
  }

  /// Builds a plan item from a database row.
  factory OrderPlanItem.fromMap(Map<String, Object?> map) {
    return OrderPlanItem(
      id: map['id'] as int?,
      foodItemId: map['food_item_id'] as int?,
      itemName: map['item_name'] as String,
      priceCents: map['price_cents'] as int,
    );
  }

  /// Converts this item to a row that belongs to the plan with [planId].
  Map<String, Object?> toMap(int planId) {
    return {
      'plan_id': planId,
      'food_item_id': foodItemId,
      'item_name': itemName,
      'price_cents': priceCents,
    };
  }
}

/// A saved order plan: a date, a target cost and the chosen items.
class OrderPlan {
  final int? id;

  /// Date stored as 'yyyy-MM-dd' (see utils/dates.dart).
  final String date;
  final int targetCents;
  final List<OrderPlanItem> items;

  const OrderPlan({
    this.id,
    required this.date,
    required this.targetCents,
    required this.items,
  });

  /// Sum of all item prices in cents.
  int get totalCents => items.fold(0, (sum, item) => sum + item.priceCents);

  /// Builds a plan from its `order_plans` row plus its already-loaded items.
  factory OrderPlan.fromMap(
    Map<String, Object?> map,
    List<OrderPlanItem> items,
  ) {
    return OrderPlan(
      id: map['id'] as int?,
      date: map['date'] as String,
      targetCents: map['target_cents'] as int,
      items: items,
    );
  }

  /// Converts the plan (without its items) to an `order_plans` row.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'target_cents': targetCents,
    };
  }
}
