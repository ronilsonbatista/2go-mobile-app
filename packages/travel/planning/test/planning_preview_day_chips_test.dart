import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  testWidgets('shows the transfer arrow when the next day changes city', (
    tester,
  ) async {
    const preview = PlanningPreview(
      id: 'trip-multi',
      status: GuestJourneyStatus.paid,
      summary: PlanningPreviewSummary(
        destinations: [
          {
            'name': 'Roma',
            'arrivalDate': '2026-12-30',
            'departureDate': '2027-01-03',
          },
          {
            'name': 'Paris',
            'arrivalDate': '2027-01-04',
            'departureDate': '2027-01-06',
          },
        ],
        totalDays: 2,
      ),
      policy: PlanningPreviewPolicy(
        visibleDayCount: 2,
        autoPaywallDelaySeconds: 0,
      ),
      visibleDays: [
        PlanningVisibleDay(
          dayNumber: 1,
          date: '2027-01-03',
          destination: 'Roma',
          title: 'Dia 1',
          activities: [],
        ),
        PlanningVisibleDay(
          dayNumber: 2,
          date: '2027-01-04',
          destination: 'Paris',
          title: 'Dia 2',
          activities: [],
        ),
      ],
      lockedDays: [],
      unlockOffer: PlanningUnlockOffer(
        code: 'PAID',
        name: 'Roteiro completo',
        price: 0,
        amount: 0,
        currency: 'BRL',
        days: 0,
        tier: '',
        available: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanningPreviewDayChips(
            preview: preview,
            selectedDayNumber: 1,
            onSelectDay: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Dom 03/01'), findsOneWidget);
    expect(find.text('Seg 04/01'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
  });
}
