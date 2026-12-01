import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import 'seed_data.dart';

/// Opens the local SQLite database and runs all queries for the app.
///
/// It is a singleton so the whole app shares one database connection.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _databaseName = 'tims_order.db';
  static const int _databaseVersion = 1;

  // Table names
  static const String foodItemsTable = 'food_items';
  static const String orderPlansTable = 'order_plans';
  static const String orderPlanItemsTable = 'order_plan_items';

  Database? _database;

  /// Returns the open database, opening (and creating) it on first use.
  Future<Database> get database async {
    return _database ??= await _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final path = join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      // SQLite has foreign keys turned off by default; we need them on so
      // deleting an order plan also deletes its items (ON DELETE CASCADE).
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
  }

  /// Creates the tables and seeds the menu. Runs only once, right after the
  /// app is installed (when the database file does not exist yet).
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $foodItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        price_cents INTEGER NOT NULL CHECK (price_cents >= 0)
      )
    ''');

    // One order plan per date. Dates are stored as 'yyyy-MM-dd' text, so
    // sorting the text also sorts by date.
    await db.execute('''
      CREATE TABLE $orderPlansTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        target_cents INTEGER NOT NULL
      )
    ''');

    // The items in each plan. The name and price are copied in when the plan
    // is saved, so an old plan stays correct even if a menu item is later
    // edited or deleted.
    await db.execute('''
      CREATE TABLE $orderPlanItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL
          REFERENCES $orderPlansTable(id) ON DELETE CASCADE,
        food_item_id INTEGER
          REFERENCES $foodItemsTable(id) ON DELETE SET NULL,
        item_name TEXT NOT NULL,
        price_cents INTEGER NOT NULL
      )
    ''');

    await _seedFoodItems(db);
  }

  /// Inserts the 20 starting menu items in a single batch.
  Future<void> _seedFoodItems(Database db) async {
    final batch = db.batch();
    for (final item in seedFoodItems) {
      batch.insert(foodItemsTable, item.toMap());
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Food items
  // ---------------------------------------------------------------------------

  /// Returns all menu items, grouped by category and sorted by name.
  Future<List<FoodItem>> getFoodItems() async {
    final db = await database;
    final rows = await db.query(foodItemsTable, orderBy: 'category, name');
    return rows.map(FoodItem.fromMap).toList();
  }
}
