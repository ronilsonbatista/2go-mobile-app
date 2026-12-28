import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/src/domain/paid_trip_controls.dart';
import 'package:twogo_trips/src/presentation/widgets/alternatives_filter_sheet.dart';

void main() {
  testWidgets('alternatives filter sheet fits Aplicar beside Limpar filtros', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showAlternativesFilterSheet(
                  context,
                  initial: const AlternativesFilter(),
                  facets: const AlternativesFacets(),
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

    expect(find.text('Limpar filtros'), findsOneWidget);
    expect(find.text('Aplicar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
