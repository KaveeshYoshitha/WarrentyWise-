import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:warrenty_wise/app/theme.dart';
import 'package:warrenty_wise/features/warranties/screens.dart';
import 'package:warrenty_wise/features/warranties/store.dart';

void main() {
  testWidgets(
    'Support destinations and warning field stay separate on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => WarrantyStore(),
          child: MaterialApp(
            theme: softTeal(),
            home: const Scaffold(body: Settings()),
          ),
        ),
      );
      Finder row(String title) => find.widgetWithText(ListTile, title);
      expect(
        tester.getRect(row('About')).top - tester.getRect(row('Help')).bottom,
        greaterThan(0),
      );
      for (final (label, content) in [
        ('Help', 'Find a receipt'),
        ('About', 'WarrentyWise'),
      ]) {
        await tester.tap(row(label));
        await tester.pumpAndSettle();
        expect(find.text(content), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tester.tap(row('Expiring soon threshold'));
      await tester.pumpAndSettle();
      final field = find.byType(TextFormField);
      await tester.enterText(field, '0');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3650 days'), findsOneWidget);
      expect(
        tester.getRect(field).top,
        greaterThan(tester.getRect(find.text('Days')).bottom),
      );
    },
  );
}
