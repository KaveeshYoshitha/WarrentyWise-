import 'package:intl/intl.dart';

enum Coverage { active, soon, expired }

class Warranty {
  const Warranty({
    this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.shop,
    required this.price,
    required this.purchase,
    required this.expiry,
    this.serial = '',
    this.notes = '',
    this.photo,
    this.receipt,
  });

  final int? id;
  final String name, brand, category, shop, serial, notes;
  final int price;
  final DateTime purchase, expiry;
  final String? photo, receipt;

  static DateTime day(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
  int daysLeft(DateTime today) => day(expiry).difference(day(today)).inDays;
  Coverage status(DateTime today, int threshold) {
    final days = daysLeft(today);
    if (days < 0) return Coverage.expired;
    return days <= threshold ? Coverage.soon : Coverage.active;
  }

  String get amount =>
      'LKR ${NumberFormat.decimalPatternDigits(locale: 'en', decimalDigits: 2).format(price / 100)}';
  static String date(DateTime value) => DateFormat('dd MMM yyyy').format(value);
  static int? parsePrice(String raw) {
    final value = raw.trim();
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(value)) return null;
    final parts = value.split('.');
    return int.parse(parts.first) * 100 +
        (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
  }

  Map<String, Object?> toMap() => {
    'name': name,
    'brand': brand,
    'category': category,
    'shop': shop,
    'price': price,
    'purchase': day(purchase).toIso8601String(),
    'expiry': day(expiry).toIso8601String(),
    'serial': serial,
    'notes': notes,
    'photo': photo,
    'receipt': receipt,
  };

  factory Warranty.fromMap(Map<String, Object?> row) => Warranty(
    id: row['id'] as int,
    name: row['name'] as String,
    brand: row['brand'] as String,
    category: row['category'] as String,
    shop: row['shop'] as String,
    price: row['price'] as int,
    purchase: DateTime.parse(row['purchase'] as String),
    expiry: DateTime.parse(row['expiry'] as String),
    serial: row['serial'] as String,
    notes: row['notes'] as String,
    photo: row['photo'] as String?,
    receipt: row['receipt'] as String?,
  );
}
