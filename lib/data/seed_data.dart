import '../models/food_item.dart';

/// Categories offered when adding or editing a menu item.
const List<String> menuCategories = ['Drinks', 'Baked Goods', 'Breakfast', 'Lunch'];

/// The 20 menu items inserted into the database the first time the app runs.
/// Names are generic coffee-shop items; prices are made up (in cents).
const List<FoodItem> seedFoodItems = [
  // Hot and cold drinks
  FoodItem(name: 'Original Blend Coffee', category: 'Drinks', priceCents: 219),
  FoodItem(name: 'Dark Roast Coffee', category: 'Drinks', priceCents: 229),
  FoodItem(name: 'Steeped Tea', category: 'Drinks', priceCents: 199),
  FoodItem(name: 'French Vanilla', category: 'Drinks', priceCents: 279),
  FoodItem(name: 'Hot Chocolate', category: 'Drinks', priceCents: 259),
  FoodItem(name: 'Latte', category: 'Drinks', priceCents: 389),
  FoodItem(name: 'Iced Coffee', category: 'Drinks', priceCents: 299),
  FoodItem(name: 'Iced Capp', category: 'Drinks', priceCents: 359),

  // Baked goods
  FoodItem(name: 'Honey Dip Donut', category: 'Baked Goods', priceCents: 169),
  FoodItem(name: 'Boston Cream Donut', category: 'Baked Goods', priceCents: 189),
  FoodItem(name: 'Chocolate Dip Donut', category: 'Baked Goods', priceCents: 169),
  FoodItem(name: 'Timbits (10 pack)', category: 'Baked Goods', priceCents: 349),
  FoodItem(name: 'Apple Fritter', category: 'Baked Goods', priceCents: 219),
  FoodItem(name: 'Blueberry Muffin', category: 'Baked Goods', priceCents: 209),

  // Breakfast
  FoodItem(name: 'Bagel with Cream Cheese', category: 'Breakfast', priceCents: 299),
  FoodItem(name: 'Bacon Breakfast Sandwich', category: 'Breakfast', priceCents: 549),
  FoodItem(name: "Farmer's Breakfast Wrap", category: 'Breakfast', priceCents: 599),

  // Lunch
  FoodItem(name: 'Chicken Bacon Ranch Wrap', category: 'Lunch', priceCents: 749),
  FoodItem(name: 'Chili', category: 'Lunch', priceCents: 529),
  FoodItem(name: 'Chicken Noodle Soup', category: 'Lunch', priceCents: 449),
];
