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

  /// Returns a copy of this item with the given fields changed.
  FoodItem copyWith({String? name, String? category, int? priceCents}) {
    return FoodItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      priceCents: priceCents ?? this.priceCents,
    );
  }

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
