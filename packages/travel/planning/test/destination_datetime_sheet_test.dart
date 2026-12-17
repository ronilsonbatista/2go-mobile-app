import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  testWidgets('Onde datetime sheet shows Horário previsto hour pills', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  DestinationDateTimeSheet.show(
                    context,
                    initialDate: DateTime(2026, 7, 25),
                    firstDate: DateTime(2026, 7, 1),
                    lastDate: DateTime(2026, 12, 31),
                    initialTime: '09:00',
                    primaryLabel: 'Próximo',
                    secondaryLabel: 'Fechar',
                  );
                },
                child: const Text('Abrir'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Horário previsto'), findsOneWidget);
    expect(find.text('09:00'), findsWidgets);
    expect(find.text('Próximo'), findsOneWidget);
    expect(find.text('Fechar'), findsOneWidget);
    final next = tester.getSize(find.widgetWithText(FilledButton, 'Próximo'));
    // Outer ring 88×42; lime face inside the 2 pt stroke is 84×38.
    expect(next.width, 88);
    expect(next.height, 42);
    expect(find.byType(DestinationDateTimeSheet), findsOneWidget);

    // Fixed-size general dialog — not a growing modal bottom sheet.
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString().contains('ModalBottomSheet'),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();
    expect(find.text('Horário previsto'), findsNothing);
  });
}
