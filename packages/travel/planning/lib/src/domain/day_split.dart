import 'models/planning_preview.dart';

/// Transfer dates where one destination leaves on the same date the next arrives.
Set<String> transferSplitDates(Iterable<dynamic> destinations) {
  final rows = <Map<String, dynamic>>[];
  for (final item in destinations) {
    if (item is Map) rows.add(Map<String, dynamic>.from(item));
  }
  final dates = <String>{};
  for (var i = 0; i < rows.length - 1; i++) {
    final departure = _dateOnly(rows[i]['departureDate']);
    final arrival = _dateOnly(rows[i + 1]['arrivalDate']);
    if (departure != null && departure == arrival) dates.add(departure);
  }
  return dates;
}

String? dayDateKey(String? isoDate) => _dateOnly(isoDate);

/// `tarde`, `noite`, or null when period and time do not say.
String? activityDayHalf(PlanningVisibleActivity activity) {
  final period = (activity.period ?? '').toLowerCase();
  if (period.contains('noite') ||
      period.contains('jantar') ||
      period.contains('night')) {
    return 'noite';
  }
  if (period.contains('tarde') ||
      period.contains('manh') ||
      period.contains('alm') ||
      period.contains('cafe') ||
      period.contains('café') ||
      period.contains('morning') ||
      period.contains('afternoon')) {
    return 'tarde';
  }
  final hour = _hour(activity.timeLabel);
  if (hour == null) return null;
  return hour >= 18 ? 'noite' : 'tarde';
}

bool activityMatchesHalf(PlanningVisibleActivity activity, String? half) {
  if (half == null) return true;
  final classified = activityDayHalf(activity);
  return classified == null || classified == half;
}

String? _dateOnly(Object? raw) {
  if (raw == null) return null;
  final text = raw.toString().trim();
  if (text.length < 10) return null;
  final key = text.substring(0, 10);
  if (DateTime.tryParse(key) == null) return null;
  return key;
}

int? _hour(String? timeLabel) {
  if (timeLabel == null) return null;
  final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(timeLabel);
  if (match == null) return null;
  return int.tryParse(match.group(1)!);
}
