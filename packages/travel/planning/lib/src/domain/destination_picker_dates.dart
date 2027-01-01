import 'models/planning_destination.dart';

/// Midnight of [value] on the local calendar, ignoring the clock.
DateTime planningCalendarDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// The calendar day after [value].
DateTime planningDayAfter(DateTime value) {
  final day = planningCalendarDay(value);
  return DateTime(day.year, day.month, day.day + 1);
}

/// Latest departure among destinations before [index], if any date is set.
///
/// Walks backward so a later destination still follows the last dated stop
/// when an intermediate destination has no departure yet.
DateTime? previousDestinationEnd(
  List<PlanningDestination> destinations,
  int index,
) {
  DateTime? latest;
  final limit = index < destinations.length ? index : destinations.length;
  for (var i = 0; i < limit; i++) {
    final parsed = DateTime.tryParse(destinations[i].departureDate);
    if (parsed == null) continue;
    final day = planningCalendarDay(parsed);
    if (latest == null || day.isAfter(latest)) {
      latest = day;
    }
  }
  return latest;
}

/// First selectable day for Chegada or Partida of destination [destinationIndex].
///
/// The first destination keeps [today]. Each later destination starts the day
/// after [previousDestinationEnd]. Partida also cannot start before this
/// destination's [currentArrival].
DateTime destinationPickerFirstDate({
  required DateTime today,
  required int destinationIndex,
  DateTime? previousDestinationEnd,
  DateTime? currentArrival,
}) {
  var first = planningCalendarDay(today);
  if (destinationIndex > 0 && previousDestinationEnd != null) {
    final next = planningDayAfter(previousDestinationEnd);
    if (next.isAfter(first)) {
      first = next;
    }
  }
  if (currentArrival != null) {
    final arrival = planningCalendarDay(currentArrival);
    if (arrival.isAfter(first)) {
      first = arrival;
    }
  }
  return first;
}

/// Initial day shown when the questionnaire calendar opens.
///
/// Later destinations with no date yet open on [firstDate], so the grid lands
/// on the allowed month. The first destination keeps the current fallback.
DateTime destinationPickerInitialDate({
  required DateTime firstDate,
  required int destinationIndex,
  required bool pickingArrival,
  String rawDate = '',
}) {
  final parsed = DateTime.tryParse(rawDate);
  if (parsed != null) {
    final day = planningCalendarDay(parsed);
    return day.isBefore(firstDate) ? firstDate : day;
  }
  if (destinationIndex > 0) return firstDate;
  final fallback = pickingArrival
      ? firstDate.add(const Duration(days: 7))
      : firstDate.add(const Duration(days: 4));
  return fallback.isBefore(firstDate) ? firstDate : fallback;
}
