import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/order_plan.dart';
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

  /// Goes up by one after every write. Screens listen to it so they can
  /// reload their data when another tab changes the database.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  void _notifyChanged() => changes.value++;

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

  /// Adds a new menu item and returns its generated id.
  Future<int> insertFoodItem(FoodItem item) async {
    final db = await database;
    final id = await db.insert(foodItemsTable, item.toMap());
    _notifyChanged();
    return id;
  }

  /// Saves changes to an existing menu item (matched by id).
  Future<void> updateFoodItem(FoodItem item) async {
    final db = await database;
    await db.update(
      foodItemsTable,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    _notifyChanged();
  }

  /// Deletes a menu item. Saved order plans keep their copy of the item's
  /// name and price; only their link to the item is cleared (ON DELETE SET NULL).
  Future<void> deleteFoodItem(int id) async {
    final db = await database;
    await db.delete(foodItemsTable, where: 'id = ?', whereArgs: [id]);
    _notifyChanged();
  }

  // ---------------------------------------------------------------------------
  // Order plans
  // ---------------------------------------------------------------------------

  /// Returns the order plan saved for [date] ('yyyy-MM-dd'), or null if none.
  Future<OrderPlan?> getOrderPlanByDate(String date) async {
    final db = await database;
    final rows = await db.query(
      orderPlansTable,
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _attachItems(db, rows.first);
  }

  /// Returns every saved order plan with its items, newest date first.
  ///
  /// Uses two queries (plans, then all plan items) instead of one query per
  /// plan, and groups the items by plan id in Dart.
  Future<List<OrderPlan>> getOrderPlans() async {
    final db = await database;
    final planRows = await db.query(orderPlansTable, orderBy: 'date DESC');
    final itemRows = await db.query(orderPlanItemsTable, orderBy: 'id');

    final itemsByPlanId = <int, List<OrderPlanItem>>{};
    for (final row in itemRows) {
      final planId = row['plan_id'] as int;
      itemsByPlanId.putIfAbsent(planId, () => []).add(OrderPlanItem.fromMap(row));
    }

    return planRows
        .map(
          (row) => OrderPlan.fromMap(row, itemsByPlanId[row['id'] as int] ?? []),
        )
        .toList();
  }

  /// Loads the items of one plan row and returns the complete OrderPlan.
  Future<OrderPlan> _attachItems(
    DatabaseExecutor db,
    Map<String, Object?> planRow,
  ) async {
    final itemRows = await db.query(
      orderPlanItemsTable,
      where: 'plan_id = ?',
      whereArgs: [planRow['id']],
      orderBy: 'id',
    );
    return OrderPlan.fromMap(
      planRow,
      itemRows.map(OrderPlanItem.fromMap).toList(),
    );
  }

  /// Saves [plan] and its items. If a plan already exists for the same date,
  /// it is replaced. Everything runs in one transaction, so a failure never
  /// leaves a plan saved without its items.
  Future<int> saveOrderPlan(OrderPlan plan) async {
    final db = await database;
    final planId = await db.transaction((txn) async {
      // Deleting the old plan also deletes its items (ON DELETE CASCADE).
      await txn.delete(
        orderPlansTable,
        where: 'date = ?',
        whereArgs: [plan.date],
      );
      final newId = await txn.insert(orderPlansTable, plan.toMap());

      final batch = txn.batch();
      for (final item in plan.items) {
        batch.insert(orderPlanItemsTable, item.toMap(newId));
      }
      await batch.commit(noResult: true);
      return newId;
    });
    _notifyChanged();
    return planId;
  }

  /// Updates an existing plan (matched by id): its date, target and items.
  ///
  /// If the new date already has a different plan, that other plan is
  /// replaced (the screen asks the user first). The old items are deleted and
  /// the new ones inserted, all in one transaction.
  Future<void> updateOrderPlan(OrderPlan plan) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        orderPlansTable,
        where: 'date = ? AND id != ?',
        whereArgs: [plan.date, plan.id],
      );
      await txn.update(
        orderPlansTable,
        plan.toMap(),
        where: 'id = ?',
        whereArgs: [plan.id],
      );
      await txn.delete(
        orderPlanItemsTable,
        where: 'plan_id = ?',
        whereArgs: [plan.id],
      );

      final batch = txn.batch();
      for (final item in plan.items) {
        batch.insert(orderPlanItemsTable, item.toMap(plan.id!));
      }
      await batch.commit(noResult: true);
    });
    _notifyChanged();
  }

  /// Deletes an order plan. Its items are removed automatically
  /// by ON DELETE CASCADE.
  Future<void> deleteOrderPlan(int id) async {
    final db = await database;
    await db.delete(orderPlansTable, where: 'id = ?', whereArgs: [id]);
    _notifyChanged();
  }
}
