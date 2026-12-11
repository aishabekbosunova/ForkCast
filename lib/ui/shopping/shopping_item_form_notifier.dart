import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../domain/models/shopping_item.dart';

/// Limits from documentation section 4.8 (the name limit is also enforced
/// by the database column).
const shoppingNameMaxLength = 60;
const shoppingMeasureMaxLength = 30;

String? validateShoppingName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Enter a name';
  if (name.length > shoppingNameMaxLength) {
    return 'At most $shoppingNameMaxLength characters';
  }
  return null;
}

String? validateShoppingMeasure(String? value) {
  if ((value?.trim().length ?? 0) > shoppingMeasureMaxLength) {
    return 'At most $shoppingMeasureMaxLength characters';
  }
  return null;
}

/// Loads the item being edited (null data = create mode, or the item was
/// deleted meanwhile) and saves the form.
class ShoppingItemFormNotifier extends AsyncNotifier<ShoppingItem?> {
  ShoppingItemFormNotifier(this.itemId);

  /// Null when creating a new item.
  final int? itemId;

  @override
  Future<ShoppingItem?> build() async {
    final id = itemId;
    if (id == null) return null;
    return ref.read(shoppingRepositoryProvider).getItem(id);
  }

  Future<void> save({required String name, String? measure}) async {
    final repository = ref.read(shoppingRepositoryProvider);
    final id = itemId;
    if (id == null) {
      await repository.addItem(name: name, measure: measure);
    } else {
      await repository.updateItem(id, name: name, measure: measure);
    }
  }
}

final shoppingItemFormNotifierProvider = AsyncNotifierProvider.autoDispose
    .family<ShoppingItemFormNotifier, ShoppingItem?, int?>(
      ShoppingItemFormNotifier.new,
    );
