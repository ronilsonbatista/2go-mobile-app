import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/day_split.dart';
import '../../domain/models/planning_preview.dart';
import '../preview/widgets/planning_preview_day_chips.dart';
import 'osm_tile_basemap.dart';

/// One stop on the day map. Coordinates come from the itinerary or meal list.
class DayMapStop {
  const DayMapStop({
    required this.title,
    this.latitude,
    this.longitude,
    this.isMeal = false,
    this.address,
  });

  final String title;
  final double? latitude;
  final double? longitude;
  final bool isMeal;
  final String? address;

  bool get hasCoordinates => latitude != null && longitude != null;
}

/// Day map from layouts Mapa / Mapa - com refeição.
///
/// The basemap is drawn from OpenStreetMap tiles. Pins are placed with Web
/// Mercator from the coordinates Core sent.
class DayMapPage extends StatefulWidget {
  const DayMapPage({
    super.key,
    required this.destinationName,
    required this.preview,
    required this.initialDayNumber,
    this.onStopTap,
    this.splitDates = const {},
    this.initialHalf,
    this.anchorLatitude,
    this.anchorLongitude,
    this.anchorTitle,
    this.anchorAddress,
    this.lodgingStops = const [],
  });

  final String destinationName;
  final PlanningPreview preview;
  final int initialDayNumber;
  final ValueChanged<DayMapStop>? onStopTap;
  final Set<String> splitDates;
  final String? initialHalf;
  final double? anchorLatitude;
  final double? anchorLongitude;
  final String? anchorTitle;
  final String? anchorAddress;

  /// Start and end lodging shown on the timeline even when the day has no
  /// activities. The first stop opens the day and the last closes it.
  final List<DayMapStop> lodgingStops;

  static List<DayMapStop> stopsForDay(PlanningVisibleDay day, {String? half}) {
    final activities = [
      for (final activity in day.activities)
        if (activityMatchesHalf(activity, half)) activity,
    ]..sort((a, b) => a.order.compareTo(b.order));
    return [
      for (final activity in activities)
        if (!activity.isTransport)
          DayMapStop(
            title: activity.title,
            latitude: activity.latitude,
            longitude: activity.longitude,
            isMeal: activity.isMeal,
            address: activity.location,
          ),
    ];
  }

  @override
  State<DayMapPage> createState() => _DayMapPageState();
}

class _DayMapPageState extends State<DayMapPage> {
  late int _dayNumber;
  String? _half;

  @override
  void initState() {
    super.initState();
    _dayNumber = widget.initialDayNumber;
    _half = widget.initialHalf;
  }

  PlanningVisibleDay? get _day {
    for (final day in widget.preview.visibleDays) {
      if (day.dayNumber == _dayNumber) return day;
    }
    return widget.preview.visibleDays.isEmpty
        ? null
        : widget.preview.visibleDays.first;
  }

  @override
  Widget build(BuildContext context) {
    final day = _day;
    final half =
        day != null && widget.splitDates.contains(dayDateKey(day.date) ?? '')
        ? _half
        : null;
    final activityStops = day == null
        ? const <DayMapStop>[]
        : DayMapPage.stopsForDay(day, half: half);
    final lodging = widget.lodgingStops;
    final stops = <DayMapStop>[
      if (lodging.isNotEmpty) lodging.first,
      ...activityStops,
      if (lodging.length > 1) lodging.last,
    ];
    final mapped = [
      for (var i = 0; i < stops.length; i++)
        if (stops[i].hasCoordinates) _IndexedStop(index: i + 1, stop: stops[i]),
      if (stops.every((s) => !s.hasCoordinates) &&
          widget.anchorLatitude != null &&
          widget.anchorLongitude != null)
        _IndexedStop(
          index: 1,
          stop: DayMapStop(
            title: widget.anchorTitle?.trim().isNotEmpty == true
                ? widget.anchorTitle!.trim()
                : widget.destinationName,
            latitude: widget.anchorLatitude,
            longitude: widget.anchorLongitude,
            address: widget.anchorAddress,
          ),
        ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _DayMapCanvas(
                    stops: mapped,
                    emptyLabel: stops.isEmpty
                        ? 'Nenhuma parada neste dia.'
                        : 'Sem coordenadas para este dia.',
                  ),
                ),
                Positioned(
                  top: 74,
                  left: 26,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.chevron_left, size: 28),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
              children: [
                Text(
                  widget.destinationName,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF000000),
                  ),
                ),
                const SizedBox(height: 22),
                PlanningPreviewDayChips(
                  preview: widget.preview,
                  selectedDayNumber: _dayNumber,
                  splitDates: widget.splitDates,
                  selectedHalf: _half,
                  onSelectDay: (day) => setState(() {
                    _dayNumber = day;
                    _half = null;
                  }),
                  onSelectHalf: (day, half) => setState(() => _half = half),
                ),
                const SizedBox(height: 20),
                if (stops.isEmpty)
                  const Text(
                    'Nenhuma parada neste dia.',
                    style: TextStyle(fontSize: 16, color: Color(0xFF5C6160)),
                  )
                else
                  for (var i = 0; i < stops.length; i++)
                    _StopRow(
                      index: i + 1,
                      stop: stops[i],
                      isLast: i == stops.length - 1,
                      onTap: widget.onStopTap == null
                          ? null
                          : () => widget.onStopTap!(stops[i]),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.index,
    required this.stop,
    required this.isLast,
    this.onTap,
  });

  final int index;
  final DayMapStop stop;
  final bool isLast;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = stop.isMeal && !stop.title.toLowerCase().contains('almoço')
        ? stop.title
        : stop.title;
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFDCD6),
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFC62F1B),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$index',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 22,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    child: CustomPaint(painter: _DashPainter()),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              child: Text(
                stop.isMeal ? '🍽️ $label' : label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF000000),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IndexedStop {
  const _IndexedStop({required this.index, required this.stop});

  final int index;
  final DayMapStop stop;
}

class _DayMapCanvas extends StatefulWidget {
  const _DayMapCanvas({required this.stops, required this.emptyLabel});

  final List<_IndexedStop> stops;
  final String emptyLabel;

  @override
  State<_DayMapCanvas> createState() => _DayMapCanvasState();
}

class _DayMapCanvasState extends State<_DayMapCanvas> {
  Offset _pan = Offset.zero;

  @override
  void didUpdateWidget(covariant _DayMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameStops(oldWidget.stops, widget.stops)) {
      _pan = Offset.zero;
    }
  }

  bool _sameStops(List<_IndexedStop> a, List<_IndexedStop> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].index != b[i].index ||
          a[i].stop.latitude != b[i].stop.latitude ||
          a[i].stop.longitude != b[i].stop.longitude) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final stops = widget.stops;
    if (stops.isEmpty) {
      return ColoredBox(
        color: const Color(0xFFE7E4E0),
        child: Center(
          child: Text(
            widget.emptyLabel,
            style: const TextStyle(fontSize: 14, color: Color(0xFF5C6160)),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final view = DayMapProjection.fit(
          stops: [for (final item in stops) item.stop],
          width: width,
          height: height,
        );
        return GestureDetector(
          key: const Key('day-map-canvas'),
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (details) {
            setState(() => _pan += details.delta);
          },
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                OsmTileBasemap(
                  centerLat: view.centerLat,
                  centerLng: view.centerLng,
                  zoom: view.zoom,
                  pan: _pan,
                ),
                CustomPaint(
                  painter: _RoutePainter(
                    points: [
                      for (final item in stops)
                        view.project(
                              item.stop.latitude!,
                              item.stop.longitude!,
                            ) +
                            _pan,
                    ],
                  ),
                ),
                for (final item in stops)
                  _pin(
                    _spread(
                      view.project(item.stop.latitude!, item.stop.longitude!) +
                          _pan,
                      item,
                      stops,
                    ),
                    item.index,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Início e fim do dia caem no mesmo ponto. Afasta o pino seguinte para os dois números aparecerem.
  Offset _spread(Offset point, _IndexedStop item, List<_IndexedStop> stops) {
    final earlier = stops.where(
      (other) =>
          other.index < item.index &&
          other.stop.latitude == item.stop.latitude &&
          other.stop.longitude == item.stop.longitude,
    );
    if (earlier.isEmpty) return point;
    final step = 12.0 * earlier.length;
    return point + Offset(step, -step);
  }

  Widget _pin(Offset point, int index) {
    return Positioned(
      key: Key('day-map-pin-$index'),
      left: point.dx - 17,
      top: point.dy - 17,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFFFDCD6),
          shape: BoxShape.circle,
        ),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFC62F1B),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.points});

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = const Color(0xFFC62F1B)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < points.length - 1; i++) {
      _dashed(canvas, points[i], points[i + 1], paint);
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 6.0;
    const gap = 5.0;
    final delta = b - a;
    final length = delta.distance;
    if (length == 0) return;
    final direction = delta / length;
    var drawn = 0.0;
    while (drawn < length) {
      final start = a + direction * drawn;
      final end = a + direction * math.min(drawn + dash, length);
      canvas.drawLine(start, end, paint);
      drawn += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      oldDelegate.points != points;
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC62F1B)
      ..strokeWidth = 2;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, y + 3),
        paint,
      );
      y += 6;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Fits a static-map viewport around the day's coordinates.
class DayMapProjection {
  const DayMapProjection({
    required this.centerLat,
    required this.centerLng,
    required this.zoom,
    required this.width,
    required this.height,
  });

  final double centerLat;
  final double centerLng;
  final int zoom;
  final double width;
  final double height;

  factory DayMapProjection.fit({
    required List<DayMapStop> stops,
    required double width,
    required double height,
  }) {
    var minLat = stops.first.latitude!;
    var maxLat = minLat;
    var minLng = stops.first.longitude!;
    var maxLng = minLng;
    for (final stop in stops) {
      minLat = math.min(minLat, stop.latitude!);
      maxLat = math.max(maxLat, stop.latitude!);
      minLng = math.min(minLng, stop.longitude!);
      maxLng = math.max(maxLng, stop.longitude!);
    }
    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;
    var zoom = 15;
    for (var candidate = 16; candidate >= 3; candidate--) {
      final probe = DayMapProjection(
        centerLat: centerLat,
        centerLng: centerLng,
        zoom: candidate,
        width: width,
        height: height,
      );
      final fits = stops.every((stop) {
        final point = probe.project(stop.latitude!, stop.longitude!);
        // O pino tem 34 pt. A margem guarda o círculo inteiro, inclusive a borda.
        const margin = 40.0;
        return point.dx >= margin &&
            point.dx <= width - margin &&
            point.dy >= margin &&
            point.dy <= height - margin;
      });
      if (fits) {
        zoom = candidate;
        break;
      }
      zoom = candidate;
    }
    return DayMapProjection(
      centerLat: centerLat,
      centerLng: centerLng,
      zoom: zoom,
      width: width,
      height: height,
    );
  }

  Offset project(double lat, double lng) {
    final world = 256 * math.pow(2, zoom).toDouble();
    final x = (lng + 180) / 360 * world;
    final latRad = lat * math.pi / 180;
    final y =
        (1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) /
        2 *
        world;
    final cx = (centerLng + 180) / 360 * world;
    final centerLatRad = centerLat * math.pi / 180;
    final cy =
        (1 -
            math.log(math.tan(centerLatRad) + 1 / math.cos(centerLatRad)) /
                math.pi) /
        2 *
        world;
    return Offset(width / 2 + (x - cx), height / 2 + (y - cy));
  }
}
