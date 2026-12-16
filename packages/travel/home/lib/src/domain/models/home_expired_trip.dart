import 'package:equatable/equatable.dart';

/// Paid trip whose `endDate` is already past.
///
/// Built only from fields `GET /trips` already returns: id, destination,
/// coverImage, startDate, endDate, premiumUnlockedAt, days.
class HomeExpiredTrip extends Equatable {
  const HomeExpiredTrip({
    required this.id,
    required this.destination,
    this.coverImageUrl,
    this.dayCount,
  });

  final String id;
  final String destination;
  final String? coverImageUrl;

  /// Inclusive day count when Core sent dates or `days[]`. Null if neither.
  final int? dayCount;

  String? get daysLabel {
    final count = dayCount;
    if (count == null || count <= 0) return null;
    return count == 1 ? '1 dia' : '$count dias';
  }

  @override
  List<Object?> get props => [id, destination, coverImageUrl, dayCount];
}
