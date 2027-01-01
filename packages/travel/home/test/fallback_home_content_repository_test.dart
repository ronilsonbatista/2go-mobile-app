import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

class _Repo implements HomeContentRepository {
  _Repo(this.items, {this.fail = false});

  List<HomeDestination> items;
  bool fail;
  int calls = 0;

  @override
  Future<List<HomeDestination>> fetchDestinations() async {
    calls++;
    if (fail) throw Exception('offline');
    return items;
  }

  @override
  Future<HomeProfile> resolveProfile({
    required bool isAuthenticated,
    String? userId,
  }) async => HomeProfile.guest();

  @override
  Future<HomeCrmSnapshot> fetchCrmSnapshot({
    required bool isAuthenticated,
    String? userId,
  }) async => HomeCrmSnapshot.empty;
}

HomeDestination _dest(String id, String image) {
  return HomeDestination(
    id: id,
    name: id,
    country: 'País',
    imageUrl: image,
    cardImageUrl: '$image-card',
  );
}

void main() {
  test('keeps the last Core catalog when a later refresh fails', () async {
    final remote = _Repo([
      _dest('paris', 'https://cdn.example/paris.jpg'),
      _dest('roma', 'https://cdn.example/roma.jpg'),
    ]);
    final fallback = _Repo([_dest('lisboa', 'local')]);
    final repo = FallbackHomeContentRepository(
      remote: remote,
      fallback: fallback,
    );

    final first = await repo.fetchDestinations();
    expect(first.map((d) => d.id), ['paris', 'roma']);

    remote.fail = true;
    final second = await repo.fetchDestinations();
    expect(second.map((d) => d.id), ['paris', 'roma']);
    expect(second.first.cardImageUrl, 'https://cdn.example/paris.jpg-card');
    expect(fallback.calls, 0);
  });

  test('uses the local catalog only before any Core success', () async {
    final remote = _Repo(const [], fail: true);
    final fallback = _Repo([_dest('lisboa', 'local')]);
    final repo = FallbackHomeContentRepository(
      remote: remote,
      fallback: fallback,
    );

    final items = await repo.fetchDestinations();
    expect(items.single.id, 'lisboa');
  });

  test('local catalog follows the questionnaire city order', () async {
    final items = await LocalHomeContentRepository().fetchDestinations();
    expect(items.map((d) => d.name).take(7), [
      'Capadócia',
      'Rio de Janeiro',
      'Nova York',
      'Paris',
      'Roma',
      'Lisboa',
      'Tóquio',
    ]);
  });

  test('strip photos prefer the card URL used by the questionnaire', () {
    const destination = HomeDestination(
      id: 'rio-de-janeiro',
      name: 'Rio de Janeiro',
      country: 'Brasil',
      imageUrl: 'https://cdn.example/rio-hero.jpg',
      cardImageUrl: 'https://cdn.example/rio-card.jpg',
      heroAssetPath: 'assets/destinations/rio-de-janeiro.jpg',
      cardAssetPath: 'assets/destinations/rio-de-janeiro-card.jpg',
    );
    expect(destination.stripImageUrl, 'https://cdn.example/rio-card.jpg');
    expect(
      destination.stripAssetPath,
      'assets/destinations/rio-de-janeiro-card.jpg',
    );
  });
}
