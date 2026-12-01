/// A menu item stored in the `food_items` table.
///
/// Prices are stored as whole cents (int) instead of doubles so that adding
/// up an order never produces rounding errors like 0.1 + 0.2 = 0.30000000004.
class FoodItem {
  final int? id;
  final String name;
  final String category;
  final int priceCents;

  const FoodItem({
    this.id,
    required this.name,
    required this.category,
    required this.priceCents,
  });

  /// Builds a FoodItem from a database row.
  factory FoodItem.fromMap(Map<String, Object?> map) {
    return FoodItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      priceCents: map['price_cents'] as int,
    );
  }

  /// Converts this item to a map for inserting/updating a database row.
  /// The id is left out when null so SQLite can auto-generate it.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'price_cents': priceCents,
    };
  }
}
