import 'package:twogo_trips/trips.dart';

/// Carrinho trip card (destino / pessoas / datas / thumb).
class CheckoutTripPreview {
  final String destination;
  final int peopleCount;
  final String datesLabel;
  final String? imageUrl;
  final String? imageAssetPath;

  const CheckoutTripPreview({
    required this.destination,
    required this.peopleCount,
    required this.datesLabel,
    this.imageUrl,
    this.imageAssetPath,
  });

  /// Design-frame stub used by goldens / layout QA.
  static const demoRoma = CheckoutTripPreview(
    destination: 'Roma',
    peopleCount: 2,
    datesLabel: '25 a 28 de julho',
  );

  String get peopleLabel =>
      peopleCount == 1 ? '1 pessoa' : '$peopleCount pessoas';

  /// Builds the cart card from the saved trip list (`GET /trips`).
  factory CheckoutTripPreview.fromTrip(TripEntity trip) {
    final destination = trip.destination.trim().isNotEmpty
        ? trip.destination.trim()
        : trip.title.trim();
    return CheckoutTripPreview(
      destination: destination.isEmpty ? 'Seu roteiro' : destination,
      peopleCount: _peopleCount(trip.preferences),
      datesLabel: _datesLabel(trip.startDate, trip.endDate),
      imageUrl: trip.coverImage,
    );
  }
}

int _peopleCount(Map<String, dynamic>? preferences) {
  final travelers = preferences?['travelers'];
  if (travelers is num && travelers > 0) return travelers.round();
  if (travelers is Map) {
    final adults = _asCount(travelers['adults'] ?? travelers['adult']);
    final children = _asCount(travelers['children'] ?? travelers['child']);
    final infants = _asCount(travelers['infants'] ?? travelers['infant']);
    final total = adults + children + infants;
    if (total > 0) return total;
  }
  return 1;
}

int _asCount(dynamic raw) {
  if (raw is num) return raw.round();
  return int.tryParse(raw?.toString() ?? '') ?? 0;
}

String _datesLabel(DateTime? start, DateTime? end) {
  if (start == null && end == null) return '';
  if (start != null && end != null) {
    if (start.month == end.month && start.year == end.year) {
      return '${start.day} a ${end.day} de ${_month(end.month)}';
    }
    return '${start.day} de ${_month(start.month)} a ${end.day} de ${_month(end.month)}';
  }
  final only = start ?? end!;
  return '${only.day} de ${_month(only.month)}';
}

String _month(int month) {
  const months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];
  if (month < 1 || month > 12) return '';
  return months[month - 1];
}
