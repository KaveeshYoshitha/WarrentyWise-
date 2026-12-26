import 'package:flutter_test/flutter_test.dart';
import 'package:warrenty_wise/features/warranties/record.dart';

void main() {
  final today = DateTime(2024, 2, 29, 23, 59);
  Warranty item(int days) => Warranty(
    name: 'Camera',
    brand: 'Canon',
    category: 'Electronics',
    shop: 'Shop',
    price: 150025,
    purchase: DateTime(2023),
    expiry: DateTime(2024, 2, 29 + days),
  );
  test('Calendar boundaries and a changed threshold', () {
    expect(item(-1).status(today, 30), Coverage.expired);
    expect(item(0).status(today, 30), Coverage.soon);
    expect(item(30).status(today, 30), Coverage.soon);
    expect(item(31).status(today, 30), Coverage.active);
    expect(item(31).status(today, 31), Coverage.soon);
    expect(item(1).daysLeft(today), 1);
  });
  test('Price accepts valid LKR amounts and rejects invalid entries', () {
    expect(Warranty.parsePrice(' 15.5 '), 1550);
    expect(Warranty.parsePrice('0'), 0);
    for (final text in [' ', '-1', '0.001', 'NaN', '1e5', '1.']) {
      expect(Warranty.parsePrice(text), isNull);
    }
  });
  test('SQLite fields round trip with date and price intact', () {
    final original = item(30);
    final restored = Warranty.fromMap({...original.toMap(), 'id': 9});
    expect(restored.toMap(), original.toMap());
    expect(restored.amount, 'LKR 1,500.25');
    expect(restored.id, 9);
  });
}
