import 'package:flutter/material.dart';

import '../../domain/models/home_destination.dart';
import '../../domain/models/home_expired_trip.dart';
import '../../domain/models/home_profile.dart';
import '../../infrastructure/local_home_content_repository.dart';
import 'home_destination_card.dart';
import 'home_destination_image.dart';
import 'home_profile_chip.dart';

/// Authenticated Home with no next paid trip (layout Home-8).
class HomeCrmEmptyBody extends StatelessWidget {
  const HomeCrmEmptyBody({
    super.key,
    required this.profile,
    required this.destinations,
    required this.expiredTrips,
    required this.onCreateItinerary,
    required this.onProfileTap,
    required this.onDestinationTap,
    this.onExpiredTripTap,
  });

  final HomeProfile profile;
  final List<HomeDestination> destinations;
  final List<HomeExpiredTrip> expiredTrips;
  final VoidCallback onCreateItinerary;
  final VoidCallback onProfileTap;
  final ValueChanged<HomeDestination> onDestinationTap;
  final ValueChanged<HomeExpiredTrip>? onExpiredTripTap;

  static const _suitcaseAsset = 'assets/home/suitcase.png';

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return ColoredBox(
      color: const Color(0xFFEBE9E6),
      child: CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, topPad + 8, 8, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: HomeProfileChip(
                profile: profile,
                onTap: onProfileTap,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Image.asset(
              _suitcaseAsset,
              package: LocalHomeContentRepository.usePackageAssetPrefix
                  ? LocalHomeContentRepository.assetPackage
                  : null,
              height: 220,
              fit: BoxFit.contain,
              semanticLabel: 'Mala de viagem',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            child: Center(
              child: SizedBox(
                width: 274,
                height: 56,
                child: FilledButton(
                  onPressed: onCreateItinerary,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF000000),
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Criar novo roteiro'),
                ),
              ),
            ),
          ),
        ),
        if (destinations.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 36),
              child: _SomethingNewStrip(
                destinations: destinations,
                onDestinationTap: onDestinationTap,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 28),
            child: _ExpiredStrip(
              trips: expiredTrips,
              onTripTap: onExpiredTripTap,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 32 + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    ),
    );
  }
}

class _SomethingNewStrip extends StatelessWidget {
  const _SomethingNewStrip({
    required this.destinations,
    required this.onDestinationTap,
  });

  final List<HomeDestination> destinations;
  final ValueChanged<HomeDestination> onDestinationTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Procurando algo novo? 🌎',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111111),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: destinations.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final destination = destinations[index];
              return HomeDestinationCard(
                destination: destination,
                width: 140,
                height: 160,
                onTap: () => onDestinationTap(destination),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ExpiredStrip extends StatelessWidget {
  const _ExpiredStrip({
    required this.trips,
    this.onTripTap,
  });

  final List<HomeExpiredTrip> trips;
  final ValueChanged<HomeExpiredTrip>? onTripTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Roteiros expirados 🗃️',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111111),
            ),
          ),
          const SizedBox(height: 6),
          if (trips.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Não temos roteiros expirados por aqui.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF5C6160),
                ),
              ),
            )
          else ...[
            const Text(
              'Ainda pretende viajar para esses destinos?',
              style: TextStyle(fontSize: 14, color: Color(0xFF5C6160)),
            ),
            const Text(
              'Aproveite a promoção e reative o roteiro com uma nova data.',
              style: TextStyle(fontSize: 14, color: Color(0xFF5C6160)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: trips.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final trip = trips[index];
                  return _ExpiredHomeCard(
                    trip: trip,
                    onTap: onTripTap == null ? null : () => onTripTap!(trip),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExpiredHomeCard extends StatelessWidget {
  const _ExpiredHomeCard({required this.trip, this.onTap});

  final HomeExpiredTrip trip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 140,
        height: 168,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.grey,
                  BlendMode.saturation,
                ),
                child: HomeDestinationImage(
                  imageUrl: trip.coverImageUrl,
                  fit: BoxFit.cover,
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'até 50% OFF',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF8EA500),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Text(
                  trip.destination,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
