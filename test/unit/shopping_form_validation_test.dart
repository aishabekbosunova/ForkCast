import 'package:flutter_test/flutter_test.dart';
import 'package:forkcast/ui/shopping/shopping_item_form_notifier.dart';

void main() {
  test('item name is required and at most 60 characters', () {
    expect(validateShoppingName(''), 'Enter a name');
    expect(validateShoppingName('   '), 'Enter a name');
    expect(validateShoppingName('Tomatoes'), isNull);
    expect(validateShoppingName('a' * 60), isNull);
    expect(validateShoppingName('a' * 61), isNotNull);
  });

  test('quantity is optional and at most 30 characters', () {
    expect(validateShoppingMeasure(null), isNull);
    expect(validateShoppingMeasure(''), isNull);
    expect(validateShoppingMeasure('2 pcs'), isNull);
    expect(validateShoppingMeasure('a' * 31), isNotNull);
  });
}
