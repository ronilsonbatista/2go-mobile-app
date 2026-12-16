import 'package:flutter/material.dart';

import '../../../domain/models/planning_highlighted_destination.dart';
import '../form_course_tokens.dart';

/// Form - Onde-5.pdf: "Destinos em alta" 16, cards 160×160, corner ~8,
/// gap 8, name 16. Hidden when the caller has no list.
class HighlightedDestinationsStrip extends StatelessWidget {
  const HighlightedDestinationsStrip({
    super.key,
    required this.destinations,
    required this.onSelected,
  });

  final List<PlanningHighlightedDestination> destinations;
  final ValueChanged<PlanningHighlightedDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    if (destinations.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text(
            'Destinos em alta ✈️',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: FormCourseTokens.black,
            ),
          ),
        ),
        const SizedBox(height: 17),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: destinations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final destination = destinations[index];
              return _HighlightedCard(
                destination: destination,
                onTap: () => onSelected(destination),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HighlightedCard extends StatelessWidget {
  const _HighlightedCard({required this.destination, required this.onTap});

  final PlanningHighlightedDestination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: destination.name,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 160,
          height: 160,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _HighlightedImage(destination: destination),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x99000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 12,
                  bottom: 15,
                  child: Text(
                    destination.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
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

class _HighlightedImage extends StatelessWidget {
  const _HighlightedImage({required this.destination});

  final PlanningHighlightedDestination destination;

  @override
  Widget build(BuildContext context) {
    final url = destination.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final fallbackUrl = destination.fallbackImageUrl?.trim();
    final primary = destination.imageUrl?.trim();
    if (fallbackUrl != null &&
        fallbackUrl.isNotEmpty &&
        fallbackUrl != primary) {
      return Image.network(
        fallbackUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _assetOrFill(),
      );
    }
    return _assetOrFill();
  }

  Widget _assetOrFill() {
    final path = destination.assetPath?.trim();
    if (path != null && path.isNotEmpty) {
      return Image.asset(
        path,
        package: destination.assetPackage,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const ColoredBox(color: Color(0xFFD9D9D9)),
      );
    }
    return const ColoredBox(color: Color(0xFFD9D9D9));
  }
}
