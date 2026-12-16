import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  testWidgets('discount sheet shows the layout copy and both actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => DiscountDurationSheet.show(context),
              child: const Text('abrir'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('O desconto vale apenas para alterar as datas'),
      findsOneWidget,
    );
    expect(find.text('Continuar, e criar um novo roteiro'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsNothing);
  });
}
