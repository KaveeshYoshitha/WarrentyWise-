import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'record.dart';

class WarrantyStore extends ChangeNotifier {
  Database? _db;
  late Directory _images;
  List<Warranty> _items = [];
  List<Warranty> get items => List.unmodifiable(_items);
  int threshold = 30;
  bool welcomed = false;
  DateTime today = DateTime.now();
  Timer? _timer;

  Future<void> open() async {
    _images = Directory(
      path.join((await getApplicationDocumentsDirectory()).path, 'photos'),
    );
    await _images.create(recursive: true);
    final db = await openDatabase(
      path.join(await getDatabasesPath(), 'warrentywise.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          '''CREATE TABLE warranties (
          id INTEGER PRIMARY KEY, name TEXT NOT NULL, brand TEXT NOT NULL,
          category TEXT NOT NULL, shop TEXT NOT NULL, price INTEGER NOT NULL CHECK(price >= 0),
          purchase TEXT NOT NULL, expiry TEXT NOT NULL CHECK(expiry >= purchase),
          serial TEXT NOT NULL, notes TEXT NOT NULL, photo TEXT, receipt TEXT)''',
        );
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value INTEGER NOT NULL)',
        );
      },
    );
    _db = db;
    final settings = {
      for (final row in await db.query('settings'))
        row['key']: row['value'] as int,
    };
    threshold = settings['threshold'] ?? 30;
    welcomed = settings['welcomed'] == 1;
    _items = (await db.query(
      'warranties',
      orderBy: 'expiry, id',
    )).map(Warranty.fromMap).toList();
    refreshDate();
  }

  void refreshDate() {
    _timer?.cancel();
    today = DateTime.now();
    _timer = Timer(
      DateTime(today.year, today.month, today.day + 1).difference(today),
      refreshDate,
    );
    notifyListeners();
  }

  Future<void> setPreference(String key, int value) async {
    await _db!.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    if (key == 'threshold') threshold = value;
    if (key == 'welcomed') welcomed = true;
    notifyListeners();
  }

  Warranty? find(int id) => _items.where((w) => w.id == id).firstOrNull;
  Coverage status(Warranty item) => item.status(today, threshold);
  File file(String name) => File(path.join(_images.path, name));
  Future<void> _discard(String? name) async {
    if (name == null) return;
    try {
      await file(name).delete();
    } on FileSystemException catch (error) {
      debugPrint(error.message);
    }
  }

  Future<int> save(Warranty value, {String? photo, String? receipt}) async {
    final old = value.id == null ? null : find(value.id!);
    final row = value.toMap();
    final added = <String>[];
    late int id;
    try {
      for (final entry in {'photo': photo, 'receipt': receipt}.entries) {
        if (entry.value == null) continue;
        final name = 'attachment_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 32)}';
        final target = file(name);
        await target.create(exclusive: true);
        added.add(name);
        await File(entry.value!).copy(target.path);
        row[entry.key] = name;
      }
      if (value.id == null) {
        id = await _db!.insert('warranties', row);
      } else {
        id = value.id!;
        final count = await _db!.update(
          'warranties',
          row,
          where: 'id = ?',
          whereArgs: [id],
        );
        if (count != 1) throw StateError('Warranty unavailable');
      }
    } catch (_) {
      for (final name in added) {
        await _discard(name);
      }
      rethrow;
    }
    final saved = Warranty.fromMap({...row, 'id': id});
    _items = [..._items.where((w) => w.id != id), saved]
      ..sort((a, b) => a.expiry.compareTo(b.expiry));
    notifyListeners();
    if (old?.photo != saved.photo) await _discard(old?.photo);
    if (old?.receipt != saved.receipt) await _discard(old?.receipt);
    return id;
  }

  Future<void> remove(Warranty item) async {
    await _db!.delete('warranties', where: 'id = ?', whereArgs: [item.id]);
    _items.removeWhere((w) => w.id == item.id);
    notifyListeners();
    await _discard(item.photo);
    await _discard(item.receipt);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _db?.close();
    super.dispose();
  }
}
