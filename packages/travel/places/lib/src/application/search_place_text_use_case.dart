import 'package:twogo_core/twogo_core.dart';
import '../domain/models/place_search_result.dart';
import '../domain/repositories/places_repository.dart';

/// Resolves a street or place name through Core text search, which returns coordinates.
class SearchPlaceTextUseCase {
  final PlacesRepository _repository;

  SearchPlaceTextUseCase({required PlacesRepository repository})
    : _repository = repository;

  Future<Result<List<PlaceSearchResult>>> call(String query) async {
    if (query.trim().isEmpty) {
      return Result.success(const []);
    }
    return _repository.searchPlaceText(query.trim());
  }
}
