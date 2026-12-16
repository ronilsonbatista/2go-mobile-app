import 'planning_activity_window.dart';
import 'planning_destination.dart';
import 'planning_interest.dart';
import 'planning_travelers.dart';

/// Answers reused when the user picks new dates for an existing trip.
///
/// Built by the app from `GET /trips/:id` (`destination`, dates, `preferences`).
/// `preferences.destinations` does not include `providerPlaceId`.
class NewDatesSeed {
  const NewDatesSeed({
    required this.tripId,
    required this.destinations,
    required this.travelers,
    required this.interests,
    required this.activityWindow,
    this.budgetLevel,
    this.travelStyle,
    this.originalArrivalDate,
    this.originalDepartureDate,
    this.hasActivityWindow = false,
  });

  final String tripId;
  final List<PlanningDestination> destinations;
  final PlanningTravelers travelers;
  final List<PlanningInterest> interests;
  final PlanningActivityWindow activityWindow;
  final String? budgetLevel;
  final String? travelStyle;
  final String? originalArrivalDate;
  final String? originalDepartureDate;

  /// True only when `preferences.activityHours` came back on the trip.
  final bool hasActivityWindow;

  bool get hasTravelers => travelers.total > 0;
  bool get hasInterests => interests.isNotEmpty;
  bool get hasBudget => budgetLevel != null && budgetLevel!.trim().isNotEmpty;

  /// Inclusive day count of the original trip, when both dates exist.
  int? get originalDayCount =>
      inclusiveDayCount(originalArrivalDate, originalDepartureDate);

  static int? inclusiveDayCount(String? startIso, String? endIso) {
    final start = startIso == null ? null : DateTime.tryParse(startIso);
    final end = endIso == null ? null : DateTime.tryParse(endIso);
    if (start == null || end == null) return null;
    final days = DateTime(end.year, end.month, end.day)
            .difference(DateTime(start.year, start.month, start.day))
            .inDays +
        1;
    return days > 0 ? days : null;
  }
}
