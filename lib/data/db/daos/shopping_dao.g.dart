// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shopping_dao.dart';

// ignore_for_file: type=lint
mixin _$ShoppingDaoMixin on DatabaseAccessor<AppDatabase> {
  $MealsTable get meals => attachedDatabase.meals;
  $ShoppingItemsTable get shoppingItems => attachedDatabase.shoppingItems;
  ShoppingDaoManager get managers => ShoppingDaoManager(this);
}

class ShoppingDaoManager {
  final _$ShoppingDaoMixin _db;
  ShoppingDaoManager(this._db);
  $$MealsTableTableManager get meals =>
      $$MealsTableTableManager(_db.attachedDatabase, _db.meals);
  $$ShoppingItemsTableTableManager get shoppingItems =>
      $$ShoppingItemsTableTableManager(_db.attachedDatabase, _db.shoppingItems);
}
