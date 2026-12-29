import 'dart:io';

import 'package:dio/dio.dart';

import '../domain/models/home_crm_snapshot.dart';
import '../domain/models/home_destination.dart';
import '../domain/models/home_profile.dart';
import '../domain/repositories/home_content_repository.dart';
import 'home_crm_remote.dart';
import 'home_destinations_parser.dart';
import 'home_profile_parser.dart';
import 'local_home_content_repository.dart';

/// Remote Home content over Core:
/// - `GET /home/destinations` (public, optional `?limit=1..50`)
/// - `GET /users/me` → nested `user.photoUrl` / `displayName`
/// - CRM: `GET /trips` + tips (see [HomeCrmRemote])
class RemoteHomeContentRepository implements HomeContentRepository {
  RemoteHomeContentRepository({
    required Dio dio,
    this.destinationsLimit = HomeDestinationsParser.defaultLimit,
    HomeDestinationsParser destinationsParser = const HomeDestinationsParser(),
    HomeProfileParser profileParser = const HomeProfileParser(),
    HomeCrmRemote? crmRemote,
  }) : _dio = dio,
       _destinationsParser = destinationsParser,
       _profileParser = profileParser,
       _crmRemote = crmRemote ?? HomeCrmRemote(dio: dio);

  final Dio _dio;
  final int destinationsLimit;
  final HomeDestinationsParser _destinationsParser;
  final HomeProfileParser _profileParser;
  final HomeCrmRemote _crmRemote;

  static const String destinationsPath = '/home/destinations';
  static const String mePath = '/users/me';

  @override
  Future<List<HomeDestination>> fetchDestinations() async {
    final limit = HomeDestinationsParser.clampLimit(destinationsLimit);
    final response = await _dio.get<dynamic>(
      destinationsPath,
      queryParameters: <String, dynamic>{'limit': limit},
      options: Options(
        // Public catalog: never trigger JWT refresh on anonymous 401s.
        extra: const <String, dynamic>{'skipAuthRefresh': true},
      ),
    );
    return attachLocalDestinationAssets(
      _destinationsParser.parse(response.data, limit: limit),
    );
  }

  @override
  Future<HomeProfile> resolveProfile({
    required bool isAuthenticated,
    String? userId,
  }) async {
    if (!isAuthenticated) {
      return HomeProfile.guest();
    }

    final fallbackName = _displayNameFrom(userId);
    final response = await _dio.get<dynamic>(mePath);
    final profile = _profileParser.parse(
      response.data,
      fallbackDisplayName: fallbackName,
    );
    final resolvedUserId = _userIdFrom(response.data) ?? userId;
    if (_avatarRemoved(resolvedUserId)) {
      return HomeProfile.authenticated(
        displayName: profile.displayName,
        photoAssetPath: profile.photoAssetPath,
        initials: profile.initials,
      );
    }
    if (profile.photoUrl != null && profile.photoUrl!.trim().isNotEmpty) {
      return profile;
    }
    final local = _localAvatarUrl(resolvedUserId);
    if (local == null) return profile;
    return HomeProfile.authenticated(
      displayName: profile.displayName,
      photoUrl: local,
      photoAssetPath: profile.photoAssetPath,
      initials: profile.initials,
    );
  }

  bool _avatarRemoved(String? userId) {
    if (userId == null || userId.trim().isEmpty) return false;
    final safe = userId.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final name = 'user-$safe.removed';
    final paths = <String>[];
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      paths.add('$home/Documents/twogo-avatars/$name');
    }
    paths.add('${Directory.systemTemp.path}/twogo-avatars/$name');
    for (final path in paths) {
      if (File(path).existsSync()) return true;
    }
    return false;
  }

  /// Only the photo saved by this account. An unscoped `current.jpg` from a
  /// previous login must not replace another person's initials.
  String? _localAvatarUrl(String? userId) {
    if (userId == null || userId.trim().isEmpty) return null;
    final safe = userId.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final name = 'user-$safe.jpg';
    final paths = <String>[];
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      paths.add('$home/Documents/twogo-avatars/$name');
    }
    paths.add('${Directory.systemTemp.path}/twogo-avatars/$name');
    for (final path in paths) {
      final file = File(path);
      try {
        if (file.existsSync() && file.lengthSync() > 0) {
          final stamp =
              '${file.lastModifiedSync().millisecondsSinceEpoch}-${file.lengthSync()}';
          return 'file://${file.path}?v=$stamp';
        }
      } on FileSystemException {
        continue;
      }
    }
    return null;
  }

  String? _userIdFrom(dynamic payload) {
    Map<String, dynamic>? user;
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final data = map['data'];
      final root = data is Map ? Map<String, dynamic>.from(data) : map;
      final nested = root['user'];
      user = nested is Map ? Map<String, dynamic>.from(nested) : root;
    }
    if (user == null) return null;
    final id = user['id'] ?? user['userId'];
    if (id == null) return null;
    final text = id.toString().trim();
    return text.isEmpty ? null : text;
  }

  @override
  Future<HomeCrmSnapshot> fetchCrmSnapshot({
    required bool isAuthenticated,
    String? userId,
  }) {
    return _crmRemote.fetch(isAuthenticated: isAuthenticated);
  }

  String _displayNameFrom(String? userId) {
    if (userId == null || userId.isEmpty) return 'Viajante';
    if (userId.contains('@')) {
      return userId.split('@').first;
    }
    return userId;
  }
}
