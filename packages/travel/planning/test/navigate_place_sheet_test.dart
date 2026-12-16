import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  testWidgets('navigate sheet shows the four layout actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                NavigatePlaceSheet.show(
                  context,
                  address: 'Piazza del Viminale, 14',
                );
              },
              child: const Text('abrir'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Selecione'), findsOneWidget);
    expect(find.text('Copiar endereço'), findsOneWidget);
    expect(find.text('Abrir no Maps'), findsOneWidget);
    expect(find.text('Abrir no Google Maps'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Selecione'), findsNothing);
  });
}
