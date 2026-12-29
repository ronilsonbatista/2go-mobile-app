import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_profile/profile.dart';

void main() {
  testWidgets(
    'saved photo sheet offers remove, crop, camera, gallery, cancel',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PhotoActionSheet(hasPhoto: true)),
        ),
      );

      expect(find.text('Remover foto'), findsOneWidget);
      expect(find.text('Editar recorte'), findsOneWidget);
      expect(find.text('Tirar nova foto'), findsOneWidget);
      expect(find.text('Escolher outra foto na galeria'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
    },
  );
}
