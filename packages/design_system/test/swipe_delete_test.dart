import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';

void main() {
  testWidgets('deleted swipe label stays fully visible', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TwoGoSwipeDelete(
            itemId: 'dinner',
            onDelete: () async {},
            child: const SizedBox(
              height: 88,
              width: 320,
              child: Text('Ristorante'),
            ),
          ),
        ),
      ),
    );

    await tester.timedDrag(
      find.text('Ristorante'),
      const Offset(-220, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump();

    final label = find.text('Excluído');
    expect(label, findsOneWidget);
    final box = tester.getRect(label);
    final row = tester.getRect(find.byType(TwoGoSwipeDelete));
    expect(box.left, greaterThanOrEqualTo(row.left));
    expect(box.right, lessThanOrEqualTo(row.right + 0.5));
    expect(box.width, greaterThan(70));

    await tester.pump(const Duration(milliseconds: 500));
  });
}
