import '../domain/models/home_crm_snapshot.dart';
import '../domain/models/home_destination.dart';
import '../domain/models/home_profile.dart';
import '../domain/repositories/home_content_repository.dart';

/// Prefers [remote] when Core is reachable; otherwise uses [fallback] stub.
///
/// Staging may still need migrate+seed — the app stays usable with local
/// destinations and email-derived initials until then.
class FallbackHomeContentRepository implements HomeContentRepository {
  FallbackHomeContentRepository({
    required HomeContentRepository remote,
    required HomeContentRepository fallback,
  }) : _remote = remote,
       _fallback = fallback;

  final HomeContentRepository _remote;
  final HomeContentRepository _fallback;

  /// Last successful Core catalog. Home and the Onde strip share this list
  /// so a later failed refresh does not swap photos or order.
  List<HomeDestination>? _lastRemoteDestinations;

  Future<List<HomeDestination>>? _destinationsInFlight;

  @override
  Future<List<HomeDestination>> fetchDestinations() {
    final pending = _destinationsInFlight;
    if (pending != null) return pending;
    final future = _fetchDestinations();
    _destinationsInFlight = future;
    return future.whenComplete(() {
      if (identical(_destinationsInFlight, future)) {
        _destinationsInFlight = null;
      }
    });
  }

  Future<List<HomeDestination>> _fetchDestinations() async {
    try {
      final items = await _remote.fetchDestinations();
      if (items.isNotEmpty) {
        _lastRemoteDestinations = List<HomeDestination>.unmodifiable(items);
        return _lastRemoteDestinations!;
      }
    } catch (_) {
      // Keep the last Core catalog when this refresh cannot reach Core.
    }
    final cached = _lastRemoteDestinations;
    if (cached != null && cached.isNotEmpty) return cached;
    return _fallback.fetchDestinations();
  }

  @override
  Future<HomeProfile> resolveProfile({
    required bool isAuthenticated,
    String? userId,
  }) async {
    if (!isAuthenticated) {
      return HomeProfile.guest();
    }

    try {
      return await _remote.resolveProfile(
        isAuthenticated: isAuthenticated,
        userId: userId,
      );
    } catch (_) {
      return _fallback.resolveProfile(
        isAuthenticated: isAuthenticated,
        userId: userId,
      );
    }
  }

  @override
  Future<HomeCrmSnapshot> fetchCrmSnapshot({
    required bool isAuthenticated,
    String? userId,
  }) async {
    if (!isAuthenticated) return HomeCrmSnapshot.empty;
    try {
      return await _remote.fetchCrmSnapshot(
        isAuthenticated: isAuthenticated,
        userId: userId,
      );
    } catch (_) {
      return await _fallback.fetchCrmSnapshot(
        isAuthenticated: isAuthenticated,
        userId: userId,
      );
    }
  }
}
