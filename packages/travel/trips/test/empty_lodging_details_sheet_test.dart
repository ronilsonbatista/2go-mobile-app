import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/trips.dart';

void main() {
  testWidgets('empty lodging sheet shows details and add action', (tester) async {
    var adds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  EmptyLodgingDetailsSheet.show(
                    context,
                    onAddLodging: () => adds++,
                  );
                },
                child: const Text('abrir'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes'), findsOneWidget);
    expect(find.text('Hospedagem'), findsOneWidget);
    expect(
      find.text('Adicionar hospedagem para estimar o deslocamento'),
      findsOneWidget,
    );
    expect(find.text('Adicionar hospedagem'), findsOneWidget);

    await tester.tap(find.text('Adicionar hospedagem'));
    await tester.pumpAndSettle();
    expect(adds, 1);
    expect(find.text('Hospedagem'), findsNothing);
  });
}
