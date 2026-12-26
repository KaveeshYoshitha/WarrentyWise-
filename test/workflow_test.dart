import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:warrenty_wise/app/theme.dart';
import 'package:warrenty_wise/features/warranties/screens.dart';
import 'package:warrenty_wise/features/warranties/store.dart';
import 'package:warrenty_wise/features/warranties/record.dart';

class MemoryStore extends WarrantyStore {
  Warranty? saved;
  @override
  List<Warranty> get items => [?saved];
  @override
  Warranty? find(int id) => saved?.id == id ? saved : null;
  @override
  Future<int> save(Warranty value, {String? photo, String? receipt}) async {
    saved = Warranty.fromMap({...value.toMap(), 'id': 1});
    notifyListeners();
    return 1;
  }
}

void main() {
  testWidgets(
    'Add validates, retains draft on Back and opens details after saving',
    (tester) async {
      final store = MemoryStore();
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider<WarrantyStore>(
          create: (_) => store,
          child: MaterialApp(theme: softTeal(), home: const Home()),
        ),
      );
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Add first warranty');
      await tester.enterText(find.byType(TextFormField).first, 'Laptop');
      await tester.pump();
      expect(find.text('Enter brand'), findsNothing);
      expect(find.text('Choose a category'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, '');
      await tap('Continue');
      expect(find.text('Enter product name'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'Laptop');
      await tester.enterText(find.byType(TextFormField).at(1), 'Lenovo');
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      await tap('Electronics');
      await tap('Continue');
      expect(find.text('Purchase & Coverage'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Laptop'), findsOneWidget);
      await tap('Continue');
      await tester.enterText(find.byType(TextFormField).at(0), 'Shop');
      await tester.pump();
      expect(find.text('Select a date'), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(1), '2000');
      await tap('Select date');
      await tap('OK');
      await tap('Select date');
      await tap('OK');
      await tap('Save warranty');
      expect(
        store.saved,
        isNotNull,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' | '),
      );
      expect(
        find.text('Warranty Details'),
        findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' | '),
      );
      expect(store.saved?.price, 200000);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Laptop'), findsOneWidget);
    },
  );
}
