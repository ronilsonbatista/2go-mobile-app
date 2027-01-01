import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

const _disabledDay = Color(0xFFB2B8B7);

int _juneYear() {
  final now = DateTime.now();
  final june16Passed = now.month > 6 || (now.month == 6 && now.day >= 16);
  return june16Passed ? now.year + 1 : now.year;
}

String _iso(int year, int month, int day) {
  final m = month.toString().padLeft(2, '0');
  final d = day.toString().padLeft(2, '0');
  return '$year-$m-$d';
}

PlanningDestination _rio(int year) => PlanningDestination(
  providerPlaceId: 'places/rio',
  name: 'Rio de Janeiro',
  city: 'Rio de Janeiro',
  country: 'Brasil',
  arrivalDate: _iso(year, 6, 16),
  arrivalTime: '09:00',
  departureDate: _iso(year, 6, 23),
  departureTime: '18:00',
);

PlanningDestination _buzios({
  String arrivalDate = '',
  String departureDate = '',
}) => PlanningDestination(
  providerPlaceId: 'places/buzios',
  name: 'Búzios, RJ, Brasil',
  city: 'Búzios',
  country: 'Brasil',
  arrivalDate: arrivalDate,
  arrivalTime: '09:00',
  departureDate: departureDate,
  departureTime: '18:00',
  order: 1,
);

Finder _dayText(String day) {
  return find.descendant(
    of: find.byType(DestinationDateTimeSheet),
    matching: find.text(day),
  );
}

Color? _dayColor(WidgetTester tester, String day) {
  final text = tester.widget<Text>(_dayText(day));
  return text.style?.color;
}

Future<void> _pumpDestinations(
  WidgetTester tester, {
  required List<PlanningDestination> destinations,
  ValueChanged<PlanningDestination>? onChanged,
}) async {
  await tester.binding.setSurfaceSize(const Size(402, 874));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: TwoGoTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DestinationsStepContent(
            destinations: destinations,
            onDestinationChanged: onChanged ?? (_) {},
            onAddDestination: () {},
            onRemoveDestination: (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('later destination starts the day after the previous end', () {
    final first = destinationPickerFirstDate(
      today: DateTime(2027, 1, 1),
      destinationIndex: 1,
      previousDestinationEnd: DateTime(2027, 6, 23),
    );
    expect(first, DateTime(2027, 6, 24));

    final partida = destinationPickerFirstDate(
      today: DateTime(2027, 1, 1),
      destinationIndex: 1,
      previousDestinationEnd: DateTime(2027, 6, 23),
      currentArrival: DateTime(2027, 6, 26),
    );
    expect(partida, DateTime(2027, 6, 26));
  });

  test('first destination keeps today as the first selectable day', () {
    final first = destinationPickerFirstDate(
      today: DateTime(2027, 1, 1),
      destinationIndex: 0,
      previousDestinationEnd: DateTime(2027, 6, 23),
    );
    expect(first, DateTime(2027, 1, 1));
  });

  test('later destination with no date opens on the allowed day', () {
    final initial = destinationPickerInitialDate(
      firstDate: DateTime(2027, 6, 24),
      destinationIndex: 1,
      pickingArrival: true,
    );
    expect(initial, DateTime(2027, 6, 24));
  });

  testWidgets(
    'Búzios Chegada opens on June after Rio ends 23 June and blocks that day',
    (tester) async {
      final year = _juneYear();
      PlanningDestination? changed;

      await _pumpDestinations(
        tester,
        destinations: [_rio(year), _buzios()],
        onChanged: (dest) => changed = dest,
      );

      await tester.tap(find.text('Chegada').at(1));
      await tester.pumpAndSettle();

      expect(find.byType(DestinationDateTimeSheet), findsOneWidget);
      expect(find.text('Junho $year'), findsOneWidget);
      expect(find.text('Janeiro ${DateTime.now().year}'), findsNothing);

      expect(_dayColor(tester, '23'), _disabledDay);
      expect(_dayColor(tester, '24'), isNot(_disabledDay));

      await tester.tap(_dayText('23'));
      await tester.pump();
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();

      expect(changed, isNotNull);
      expect(changed!.arrivalDate, _iso(year, 6, 24));
    },
  );

  testWidgets('Búzios Partida stays after Rio end and after Búzios arrival', (
    tester,
  ) async {
    final year = _juneYear();
    PlanningDestination? changed;

    await _pumpDestinations(
      tester,
      destinations: [
        _rio(year),
        _buzios(arrivalDate: _iso(year, 6, 24)),
      ],
      onChanged: (dest) => changed = dest,
    );

    await tester.tap(find.text('Partida').at(1));
    await tester.pumpAndSettle();

    expect(find.byType(DestinationDateTimeSheet), findsOneWidget);
    expect(find.text('Junho $year'), findsOneWidget);
    expect(_dayColor(tester, '23'), _disabledDay);
    expect(_dayColor(tester, '24'), isNot(_disabledDay));

    await tester.tap(_dayText('23'));
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(changed, isNotNull);
    expect(changed!.departureDate, isNot(_iso(year, 6, 23)));
    final saved = DateTime.parse(changed!.departureDate);
    expect(saved.isAfter(DateTime(year, 6, 23)), isTrue);
  });

  testWidgets('first destination Chegada still opens from today', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: DestinationCardWidget(
              index: 0,
              destination: const PlanningDestination(
                providerPlaceId: 'places/rio',
                name: 'Rio de Janeiro',
                arrivalDate: '',
                arrivalTime: '09:00',
                departureDate: '',
                departureTime: '18:00',
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Chegada'));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = today.add(const Duration(days: 7));
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    expect(
      find.text('${months[initial.month - 1]} ${initial.year}'),
      findsOneWidget,
    );
  });
}
