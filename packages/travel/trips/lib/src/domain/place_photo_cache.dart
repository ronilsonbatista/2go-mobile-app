import 'entities/itinerary_item_entity.dart';
import 'paid_trip_controls.dart';
import 'place_details_view_data.dart';

/// URL e identidade do item que o card já mostrou. Sem bitmap.
class CachedPlacePhoto {
  final String url;
  final PlacePhotoCredit? credit;

  const CachedPlacePhoto({required this.url, this.credit});
}

class CachedPlaceDetails {
  final String itemId;
  final String? providerPlaceId;
  final String? imageUrl;
  final VerifiedPlaceDetails? verified;
  final List<CachedPlacePhoto> photos;
  final bool fetched;

  const CachedPlaceDetails({
    required this.itemId,
    this.providerPlaceId,
    this.imageUrl,
    this.verified,
    this.photos = const [],
    this.fetched = false,
  });
}

/// Reuso curto da ficha aberta nesta visita. Só texto e URL.
class PlacePhotoCache {
  PlacePhotoCache._();

  static final PlacePhotoCache instance = PlacePhotoCache._();

  static const maxEntries = 20;

  final Map<String, CachedPlaceDetails> _byItem = {};

  void clear() => _byItem.clear();

  void forget(String itemId) {
    final id = itemId.trim();
    if (id.isEmpty) return;
    _byItem.remove(id);
  }

  /// Recarregar a viagem descarta ficha de item trocado, apagado ou com outra foto.
  void retainTrip(Iterable<ItineraryItemEntity> items) {
    final live = <String, ItineraryItemEntity>{
      for (final item in items) item.id: item,
    };
    final stale = <String>[];
    for (final entry in _byItem.entries) {
      final item = live[entry.key];
      if (item == null || !_sameIdentity(entry.value, item)) {
        stale.add(entry.key);
      }
    }
    for (final id in stale) {
      _byItem.remove(id);
    }
  }

  CachedPlaceDetails? read(String itemId) {
    final id = itemId.trim();
    if (id.isEmpty) return null;
    return _byItem[id];
  }

  bool hasImage(String itemId) {
    final cached = read(itemId);
    return cached != null && cached.photos.isNotEmpty;
  }

  /// Crédito vem do detalhe. A URL do card sozinha não dispensa essa leitura.
  bool needsFetch(ItineraryItemEntity item) {
    final cached = read(item.id);
    if (cached == null || !_sameIdentity(cached, item)) return true;
    return !cached.fetched || cached.verified == null;
  }

  void rememberItem(ItineraryItemEntity item) {
    final url = photoUrlForItem(item);
    final current = read(item.id);
    if (current != null && !_sameIdentity(current, item)) {
      _byItem.remove(item.id);
    }
    final kept = read(item.id);
    if (url == null && kept != null) return;
    _put(
      item.id,
      CachedPlaceDetails(
        itemId: item.id,
        providerPlaceId: _placeId(item),
        imageUrl: url ?? kept?.imageUrl,
        verified: kept?.verified,
        photos: url == null
            ? (kept?.photos ?? const [])
            : [
                CachedPlacePhoto(url: url),
                ...?kept?.photos.where((photo) => photo.url != url),
              ],
        fetched: kept?.fetched ?? false,
      ),
    );
  }

  void rememberVerified(
    ItineraryItemEntity item,
    VerifiedPlaceDetails? verified,
  ) {
    final id = item.id.trim();
    if (id.isEmpty) return;
    final photos = <CachedPlacePhoto>[];
    for (final photo in verified?.photos ?? const <PlacePhoto>[]) {
      final uri = photo.photoUri?.trim();
      if (uri == null || uri.isEmpty) continue;
      photos.add(
        CachedPlacePhoto(url: uri, credit: PlacePhotoCredit.fromPhoto(photo)),
      );
    }
    final current = read(id);
    final cardUrl = photoUrlForItem(item) ?? current?.imageUrl;
    if (photos.isEmpty && cardUrl != null && cardUrl.isNotEmpty) {
      photos.add(CachedPlacePhoto(url: cardUrl));
    }
    _put(
      id,
      CachedPlaceDetails(
        itemId: id,
        providerPlaceId: _placeId(item),
        imageUrl: cardUrl,
        verified: verified ?? current?.verified,
        photos: photos.isNotEmpty ? photos : (current?.photos ?? const []),
        fetched: true,
      ),
    );
  }

  VerifiedPlaceDetails? verifiedFor(ItineraryItemEntity item) {
    final cached = read(item.id);
    if (cached == null || !_sameIdentity(cached, item)) return null;
    return cached.verified;
  }

  String? fallbackUrl(ItineraryItemEntity item) {
    final direct = photoUrlForItem(item);
    if (direct != null) return direct;
    final cached = read(item.id);
    if (cached == null || !_sameIdentity(cached, item)) return null;
    if (cached.photos.isEmpty) return cached.imageUrl;
    return cached.photos.first.url;
  }

  List<PlacePhotoCredit> creditsFor(ItineraryItemEntity item) {
    final cached = read(item.id);
    if (cached == null || !_sameIdentity(cached, item)) return const [];
    return [
      for (final photo in cached.photos)
        if (photo.credit != null) photo.credit!,
    ];
  }

  void _put(String id, CachedPlaceDetails value) {
    _byItem.remove(id);
    _byItem[id] = value;
    while (_byItem.length > maxEntries) {
      _byItem.remove(_byItem.keys.first);
    }
  }

  bool _sameIdentity(CachedPlaceDetails cached, ItineraryItemEntity item) {
    if (cached.itemId != item.id) return false;
    if ((cached.providerPlaceId ?? '') != (_placeId(item) ?? '')) return false;
    final url = photoUrlForItem(item);
    if (cached.imageUrl != null && url != null && cached.imageUrl != url) {
      return false;
    }
    return true;
  }

  String? _placeId(ItineraryItemEntity item) {
    final id = item.providerPlaceId?.trim();
    if (id == null || id.isEmpty) return null;
    return id;
  }
}

/// URL já conhecida do item. Refeição só entra quando o próprio item traz foto.
String? photoUrlForItem(ItineraryItemEntity item) {
  final image = item.imageUrl?.trim();
  if (image != null && image.isNotEmpty) return image;
  if (!categoryIsFood(item.category)) return null;
  final link = item.externalLink?.trim() ?? '';
  if (_looksLikeImageUrl(link)) return link;
  return null;
}

bool _looksLikeImageUrl(String raw) {
  final value = raw.toLowerCase();
  if (!value.startsWith('http://') && !value.startsWith('https://')) {
    return false;
  }
  return value.contains('place-photos') ||
      value.contains('/uploads/') ||
      value.contains('4sqi.net') ||
      value.contains('wikimedia.org') ||
      value.endsWith('.jpg') ||
      value.endsWith('.jpeg') ||
      value.endsWith('.png') ||
      value.endsWith('.webp');
}
