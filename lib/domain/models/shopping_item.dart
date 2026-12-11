/// One line of the shopping list.
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.isChecked,
    required this.createdAt,
    this.measure,
    this.mealId,
    this.mealName,
  });

  final int id;
  final String name;
  final String? measure;
  final bool isChecked;
  final DateTime createdAt;

  /// The recipe this item came from; null for items added by hand.
  final String? mealId;
  final String? mealName;
}
