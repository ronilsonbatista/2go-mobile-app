import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  test('split date is the shared departure and next arrival', () {
    final dates = transferSplitDates([
      {
        'name': 'Roma',
        'arrivalDate': '2026-07-25',
        'departureDate': '2026-07-28',
      },
      {
        'name': 'Florença',
        'arrivalDate': '2026-07-28',
        'departureDate': '2026-07-31',
      },
    ]);
    expect(dates, {'2026-07-28'});
  });

  test('afternoon and night follow period, then clock', () {
    const afternoon = PlanningVisibleActivity(
      title: 'Panteão',
      category: 'ATTRACTION',
      period: 'TARDE',
      cost: 0,
      order: 1,
      sourceType: 'TRIP_ITEM',
    );
    const dinner = PlanningVisibleActivity(
      title: 'Jantar',
      category: 'RESTAURANT',
      period: 'Jantar',
      cost: 0,
      order: 2,
      sourceType: 'TRIP_ITEM',
    );
    const late = PlanningVisibleActivity(
      title: 'Passeio',
      category: 'ATTRACTION',
      timeLabel: '19:30',
      cost: 0,
      order: 3,
      sourceType: 'TRIP_ITEM',
    );
    expect(activityDayHalf(afternoon), 'tarde');
    expect(activityDayHalf(dinner), 'noite');
    expect(activityDayHalf(late), 'noite');
    expect(activityMatchesHalf(afternoon, 'noite'), isFalse);
    expect(activityMatchesHalf(dinner, 'noite'), isTrue);
  });
}
