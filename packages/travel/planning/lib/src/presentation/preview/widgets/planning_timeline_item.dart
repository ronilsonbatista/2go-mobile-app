import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../../domain/models/planning_preview.dart';

/// Timeline node styles for the day-1 preview.
enum PlanningTimelineNodeStyle { dashed, solid }

/// Card corner radius from the 72 dpi render of the timeline card.
const double _kPreviewCardRadius = 10;

/// Activity title size — design/user shots read ~15–16pt, not titleSmall (12).
const TextStyle _kActivityTitleStyle = TextStyle(
  fontFamily: TwoGoTypography.fontFamily,
  fontSize: 16,
  fontWeight: FontWeight.w700,
  height: 1.3,
  color: TwoGoColors.contentPrimary,
);

class PlanningTimelineItem extends StatelessWidget {
  final PlanningVisibleActivity activity;
  final bool isLast;
  final PlanningTimelineNodeStyle nodeStyle;
  final ValueChanged<Uri>? onOpenUrl;
  final ImageProvider Function(String url)? imageProviderBuilder;
  final VoidCallback? onMenuTap;
  final VoidCallback? onRecommendationsTap;
  final VoidCallback? onTap;

  const PlanningTimelineItem({
    super.key,
    required this.activity,
    this.isLast = false,
    this.nodeStyle = PlanningTimelineNodeStyle.solid,
    this.onOpenUrl,
    this.imageProviderBuilder,
    this.onMenuTap,
    this.onRecommendationsTap,
    this.onTap,
  });

  static String? mapUrl({double? latitude, double? longitude}) {
    if (latitude == null || longitude == null) return null;
    return 'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
  }

  static String costLabel(double cost) {
    if (cost <= 0) return 'Grátis';
    if (cost < 25) return '\$';
    if (cost < 60) return '\$\$';
    return '\$\$\$';
  }

  static String? transitBetween(
    PlanningVisibleActivity a,
    PlanningVisibleActivity b,
  ) {
    if (a.latitude == null ||
        a.longitude == null ||
        b.latitude == null ||
        b.longitude == null) {
      return null;
    }
    final meters = _haversineMeters(
      a.latitude!,
      a.longitude!,
      b.latitude!,
      b.longitude!,
    );
    if (meters < 80) return null;
    final km = meters / 1000.0;
    final minutes = math.max(5, (meters / 80).round()); // ~walking
    final kmLabel = km < 10
        ? km.toStringAsFixed(1).replaceAll('.', ',')
        : km.round().toString();
    return 'Deslocamento: $kmLabel KM ($minutes minutos)';
  }

  static double _haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371000.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  static double _rad(double deg) => deg * math.pi / 180.0;

  bool get _mealSelected {
    if (!activity.isMeal) return false;
    final hasPlace = activity.providerPlaceId?.trim().isNotEmpty ?? false;
    if (hasPlace) return true;
    return !MealTypeAssets.isGenericMealTitle(activity.title) &&
        (activity.latitude != null ||
            (activity.imageUrl?.trim().isNotEmpty ?? false));
  }

  @override
  Widget build(BuildContext context) {
    if (activity.isTransport) {
      return _TransportRow(
        label: activity.timeLabel?.isNotEmpty == true
            ? activity.timeLabel!
            : (activity.title.isNotEmpty ? activity.title : 'Deslocamento'),
        isLast: isLast,
      );
    }

    final mealSelected = _mealSelected;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: _TimelineRail(
              style: nodeStyle,
              isLast: isLast,
              filled: activity.isMeal && mealSelected,
              mealNode: activity.isMeal,
              mealSelected: mealSelected,
              child: activity.isMeal
                  ? (mealSelected
                        ? const Icon(
                            Icons.check,
                            size: 12,
                            color: TwoGoColors.neutral0,
                          )
                        : null)
                  : null,
            ),
          ),
          // Roma - convidado.pdf: cards start at x=60. Gutter 24 + rail 24 + 12.
          const SizedBox(width: TwoGoSpacing.sm),
          Expanded(
            child: Padding(
              // Roma - convidado.pdf: 16 pt between timeline cards.
              padding: const EdgeInsets.only(bottom: 16),
              child: activity.isMeal
                  ? _MealCard(
                      activity: activity,
                      selected: mealSelected,
                      imageProviderBuilder: imageProviderBuilder,
                      onTap: onTap,
                      onRecommendationsTap: onRecommendationsTap,
                      onMenuTap: onMenuTap,
                    )
                  : _AttractionCard(
                      activity: activity,
                      imageProviderBuilder: imageProviderBuilder,
                      onMenuTap: onMenuTap,
                      onTap: onTap,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Static lodging CTA at the top of the day timeline (guest preview).
class PlanningLodgingTimelineItem extends StatelessWidget {
  const PlanningLodgingTimelineItem({
    super.key,
    this.onTap,
    this.title,
    this.subtitle,
  });

  final VoidCallback? onTap;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 24,
            child: _TimelineRail(
              style: PlanningTimelineNodeStyle.dashed,
              isLast: false,
              lodgingNode: true,
              child: Icon(
                Icons.home_outlined,
                size: 12,
                color: Color(0xFF353838),
              ),
            ),
          ),
          const SizedBox(width: TwoGoSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Material(
                color: const Color(0xFFEBE9E6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_kPreviewCardRadius),
                  side: const BorderSide(color: Color(0xFFDEE0E0)),
                ),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(_kPreviewCardRadius),
                  child: SizedBox(
                    height: 84,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F2EF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.apartment_outlined,
                              size: 22,
                              color: TwoGoColors.neutral600,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  (title?.trim().isNotEmpty ?? false)
                                      ? title!.trim()
                                      : 'Adicionar hospedagem',
                                  style: _kActivityTitleStyle.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (subtitle?.trim().isNotEmpty ?? false)
                                      ? subtitle!.trim()
                                      : 'para estimar o deslocamento',
                                  style: TwoGoTypography.labelSmall.copyWith(
                                    color: const Color(0xFF848A89),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlanningTransitLabel extends StatelessWidget {
  const PlanningTransitLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 48, bottom: 16),
      child: Text(
        label,
        style: TwoGoTypography.labelSmall.copyWith(
          color: TwoGoColors.contentSecondary,
        ),
      ),
    );
  }
}

class _TimelineRail extends StatelessWidget {
  const _TimelineRail({
    required this.style,
    required this.isLast,
    this.child,
    this.filled = false,
    this.mealNode = false,
    this.mealSelected = false,
    this.lodgingNode = false,
  });

  final PlanningTimelineNodeStyle style;
  final bool isLast;
  final Widget? child;
  final bool filled;
  final bool mealNode;
  final bool mealSelected;
  final bool lodgingNode;

  @override
  Widget build(BuildContext context) {
    final isDashed = style == PlanningTimelineNodeStyle.dashed;
    // Roma.pdf: activity node 20 white, ring 24 #B2B0AD.
    // Recomendações selecionados: meal node 24; chosen meal is black with check.
    // Lodging node 20 #F4F2EF with inner 16.
    final double size;
    final Color fill;
    final Color ring;
    if (mealNode && mealSelected) {
      size = 24;
      fill = const Color(0xFF000000);
      ring = const Color(0xFF000000);
    } else if (mealNode) {
      size = 24;
      fill = const Color(0xFFF4F2EF);
      ring = const Color(0xFF848A89);
    } else if (lodgingNode) {
      size = 20;
      fill = const Color(0xFFF4F2EF);
      ring = const Color(0xFFF4F2EF);
    } else {
      size = 20;
      fill = const Color(0xFFFFFFFF);
      ring = const Color(0xFFB2B0AD);
    }
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(color: ring, width: 2),
          ),
          child:
              child ??
              (lodgingNode
                  ? null
                  : Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF353838),
                        shape: BoxShape.circle,
                      ),
                    )),
        ),
        if (!isLast)
          Expanded(
            child: CustomPaint(
              painter: _RailPainter(dashed: isDashed),
              child: const SizedBox(width: 2),
            ),
          ),
      ],
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({required this.dashed});

  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TwoGoColors.neutral800
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final x = size.width / 2;
    if (!dashed) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      return;
    }
    const dash = 4.0;
    const gap = 3.0;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + dash, size.height)),
        paint,
      );
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _RailPainter oldDelegate) =>
      oldDelegate.dashed != dashed;
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.activity,
    required this.selected,
    this.imageProviderBuilder,
    this.onTap,
    this.onRecommendationsTap,
    this.onMenuTap,
  });

  final PlanningVisibleActivity activity;
  final bool selected;
  final ImageProvider Function(String url)? imageProviderBuilder;
  final VoidCallback? onTap;
  final VoidCallback? onRecommendationsTap;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    final asset = MealTypeAssets.resolve(
      category: activity.category,
      title: activity.title,
      period: activity.period,
    );
    final remote = activity.imageUrl?.trim();
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 60,
        height: 60,
        child: remote != null && remote.isNotEmpty
            ? Image(
                image: ResizeImage.resizeIfNeeded(
                  (60 * MediaQuery.devicePixelRatioOf(context)).round(),
                  (60 * MediaQuery.devicePixelRatioOf(context)).round(),
                  imageProviderBuilder?.call(remote) ?? NetworkImage(remote),
                ),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                  MealTypeAssets.pathFor(asset),
                  package: MealTypeAssets.package,
                  fit: BoxFit.cover,
                ),
              )
            : Image.asset(
                MealTypeAssets.pathFor(asset),
                package: MealTypeAssets.package,
                fit: BoxFit.cover,
              ),
      ),
    );

    return Material(
      color: const Color(0xFFEBE9E6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_kPreviewCardRadius),
        side: const BorderSide(color: Color(0xFFDEE0E0)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_kPreviewCardRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 84),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                thumb,
                const SizedBox(width: 16),
                Expanded(
                  child: selected
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (activity.timeLabel != null &&
                                activity.timeLabel!.trim().isNotEmpty)
                              Text(
                                activity.timeLabel!,
                                style: TwoGoTypography.labelMedium.copyWith(
                                  color: TwoGoColors.contentSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            Text(activity.title, style: _kActivityTitleStyle),
                            if (activity.cost > 0)
                              Text(
                                PlanningTimelineItem.costLabel(activity.cost),
                                style: TwoGoTypography.labelMedium.copyWith(
                                  color: TwoGoColors.info,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(activity.title, style: _kActivityTitleStyle),
                            const SizedBox(height: 3),
                            GestureDetector(
                              onTap: onRecommendationsTap,
                              child: Text(
                                'Ver recomendações',
                                style: TwoGoTypography.labelMedium.copyWith(
                                  color: const Color(0xFF848A89),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                GestureDetector(
                  onTap: onMenuTap,
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: TwoGoColors.neutral600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttractionCard extends StatelessWidget {
  const _AttractionCard({
    required this.activity,
    this.imageProviderBuilder,
    this.onMenuTap,
    this.onTap,
  });

  final PlanningVisibleActivity activity;
  final ImageProvider Function(String url)? imageProviderBuilder;
  final VoidCallback? onMenuTap;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cost = PlanningTimelineItem.costLabel(activity.cost);
    final isFree = activity.cost <= 0;

    return Material(
      color: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_kPreviewCardRadius),
        side: const BorderSide(color: Color(0xFFDEE0E0)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_kPreviewCardRadius),
        child: SizedBox(
          height: 84,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 60,
                  height: 60,
                  child:
                      (activity.imageUrl != null &&
                          activity.imageUrl!.isNotEmpty)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image(
                            image: ResizeImage.resizeIfNeeded(
                              (60 * MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                              (60 * MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                              imageProviderBuilder != null
                                  ? imageProviderBuilder!(activity.imageUrl!)
                                  : NetworkImage(activity.imageUrl!),
                            ),
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _thumbFallback(),
                          ),
                        )
                      : _thumbFallback(),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Roma - convidado.pdf: time 14 #5C6160 above the title.
                      if (activity.timeLabel != null &&
                          activity.timeLabel!.trim().isNotEmpty) ...[
                        Text(
                          activity.timeLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TwoGoTypography.labelMedium.copyWith(
                            color: const Color(0xFF5C6160),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              activity.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _kActivityTitleStyle,
                            ),
                          ),
                          const SizedBox(width: TwoGoSpacing.xs),
                          Text(
                            cost,
                            style: TwoGoTypography.labelMedium.copyWith(
                              color: isFree
                                  ? const Color(0xFFA4BC00)
                                  : TwoGoColors.info,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onMenuTap,
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.only(
                      left: 2,
                      top: 4,
                      bottom: 4,
                      right: 0,
                    ),
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: TwoGoColors.neutral600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumbFallback() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TwoGoColors.neutral100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Icon(
          Icons.place_outlined,
          size: 22,
          color: TwoGoColors.neutral500,
        ),
      ),
    );
  }
}

class _TransportRow extends StatelessWidget {
  const _TransportRow({required this.label, required this.isLast});

  final String label;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 48, bottom: isLast ? 0 : 16),
      child: Text(
        label.startsWith('Deslocamento') ? label : 'Deslocamento: $label',
        style: TwoGoTypography.labelSmall.copyWith(
          color: TwoGoColors.contentSecondary,
        ),
      ),
    );
  }
}
