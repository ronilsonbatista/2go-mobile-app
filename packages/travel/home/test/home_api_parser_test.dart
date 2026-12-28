import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

void main() {
  group('HomeDestinationsParser', () {
    const parser = HomeDestinationsParser();

    test('reads data.items from raw Core envelope (not root items)', () {
      final destinations = parser.parse({
        'success': true,
        'timestamp': '2026-11-18T12:00:00.000Z',
        'items': [
          // Poison root-level items — must be ignored.
          {
            'id': 'root-poison',
            'name': 'Poison',
            'country': 'X',
            'imageUrl': 'https://cdn.example/poison.jpg',
            'sortOrder': 0,
            'active': true,
          },
        ],
        'data': {
          'items': [
            {
              'id': 'capadocia',
              'slug': 'capadocia',
              'name': 'Capadócia',
              'country': 'Turquia',
              'imageUrl': 'https://cdn.example/capadocia.jpg',
              'cardImageUrl': 'https://cdn.example/capadocia-card.jpg',
              'providerPlaceId': 'places/ChIJcapadocia',
              'sortOrder': 2,
              'active': true,
            },
            {
              'id': 'rio-de-janeiro',
              'name': 'Rio de Janeiro',
              'country': 'Brasil',
              'imageUrl': 'https://cdn.example/rio.jpg',
              'providerPlaceId': 'places/ChIJrio',
              'sortOrder': 1,
              'active': true,
            },
            {
              'id': 'hidden',
              'name': 'Hidden',
              'country': 'X',
              'imageUrl': 'https://cdn.example/hidden.jpg',
              'providerPlaceId': 'places/ChIJhidden',
              'sortOrder': 0,
              'active': false,
            },
          ],
        },
      });

      expect(destinations.map((d) => d.id), ['rio-de-janeiro', 'capadocia']);
      expect(destinations.first.imageUrl, 'https://cdn.example/rio.jpg');
      expect(destinations.first.providerPlaceId, 'places/ChIJrio');
      expect(
        destinations.last.cardImageUrl,
        'https://cdn.example/capadocia-card.jpg',
      );
      expect(destinations.last.providerPlaceId, 'places/ChIJcapadocia');
      expect(
        destinations,
        isNot(
          contains(
            predicate((HomeDestination d) {
              return d.id == 'root-poison' || d.id == 'hidden';
            }),
          ),
        ),
      );
    });

    test('parses unwrapped { items } after ApiEnvelopeInterceptor', () {
      final destinations = parser.parse({
        'items': [
          {
            'slug': 'nova-york',
            'name': 'Nova York',
            'country': 'EUA',
            'imageUrl': 'https://cdn.example/ny.jpg',
            'providerPlaceId': 'places/ChIJny',
            'sortOrder': 0,
            'active': true,
          },
        ],
      });

      expect(destinations, hasLength(1));
      expect(destinations.single.id, 'nova-york');
      expect(destinations.single.providerPlaceId, 'places/ChIJny');
      expect(destinations.single.hasRemoteHero, isTrue);
    });

    test('keeps providerPlaceId when present on data.items', () {
      final destinations = parser.parse({
        'success': true,
        'data': {
          'items': [
            {
              'id': 'lisboa',
              'name': 'Lisboa',
              'country': 'Portugal',
              'imageUrl': 'https://cdn.example/lisboa.jpg',
              'providerPlaceId': 'places/ChIJlisboa',
              'sortOrder': 0,
              'active': true,
            },
          ],
        },
      });

      expect(destinations, hasLength(1));
      expect(destinations.single.providerPlaceId, 'places/ChIJlisboa');
    });

    test('excludes items when providerPlaceId is absent, null, or blank', () {
      final destinations = parser.parse({
        'items': [
          {
            'id': 'missing-field',
            'name': 'Missing',
            'country': 'X',
            'imageUrl': 'https://cdn.example/m.jpg',
            'sortOrder': 0,
            'active': true,
          },
          {
            'id': 'null-field',
            'name': 'Null',
            'country': 'X',
            'imageUrl': 'https://cdn.example/n.jpg',
            'providerPlaceId': null,
            'sortOrder': 1,
            'active': true,
          },
          {
            'id': 'blank-field',
            'name': 'Blank',
            'country': 'X',
            'imageUrl': 'https://cdn.example/b.jpg',
            'providerPlaceId': '   ',
            'sortOrder': 2,
            'active': true,
          },
          {
            'id': 'ok',
            'name': 'Ok',
            'country': 'BR',
            'imageUrl': 'https://cdn.example/ok.jpg',
            'providerPlaceId': 'places/ChIJok',
            'sortOrder': 3,
            'active': true,
          },
        ],
      });

      expect(destinations.map((d) => d.id), ['ok']);
      expect(destinations.single.providerPlaceId, 'places/ChIJok');
    });

    test('clampLimit enforces Core 1..50 and parse respects limit', () {
      expect(HomeDestinationsParser.clampLimit(null), 50);
      expect(HomeDestinationsParser.clampLimit(0), 1);
      expect(HomeDestinationsParser.clampLimit(-3), 1);
      expect(HomeDestinationsParser.clampLimit(1), 1);
      expect(HomeDestinationsParser.clampLimit(50), 50);
      expect(HomeDestinationsParser.clampLimit(99), 50);

      final items = List.generate(12, (i) {
        return {
          'id': 'd$i',
          'name': 'Dest $i',
          'country': 'BR',
          'imageUrl': 'https://cdn.example/$i.jpg',
          'providerPlaceId': 'places/ChIJ$i',
          'sortOrder': i,
          'active': true,
        };
      });

      final limited = parser.parse({'items': items}, limit: 3);
      expect(limited, hasLength(3));
      expect(limited.map((d) => d.id), ['d0', 'd1', 'd2']);
    });
  });

  group('HomeProfileParser', () {
    const parser = HomeProfileParser();

    test('reads nested user.photoUrl null as initials (no photo)', () {
      final profile = parser.parse({
        'success': true,
        'data': {
          'user': {
            'id': 'usr_1',
            'displayName': 'Gustavo Vieira',
            'photoUrl': null,
          },
        },
        'timestamp': '2026-11-18T12:00:00.000Z',
      });

      expect(profile.isAuthenticated, isTrue);
      expect(profile.photoUrl, isNull);
      expect(profile.hasPhoto, isFalse);
      expect(profile.displayName, 'Gustavo Vieira');
      expect(profile.initials, 'GV');
    });

    test('reads nested user.photoUrl when present', () {
      final profile = parser.parse({
        'user': {
          'id': 'usr_2',
          'displayName': 'Ana',
          'photoUrl': 'https://cdn.example/ana.jpg',
        },
      });

      expect(profile.hasPhoto, isTrue);
      expect(profile.photoUrl, 'https://cdn.example/ana.jpg');
      expect(profile.initials, 'AN');
    });

    test('empty photoUrl string is treated as no photo', () {
      final profile = parser.parse({
        'user': {'id': 'usr_3', 'displayName': 'Bo', 'photoUrl': '   '},
      });

      expect(profile.hasPhoto, isFalse);
      expect(profile.photoUrl, isNull);
    });
  });

  group('RemoteHomeContentRepository', () {
    test('GET /home/destinations sends clamped limit query', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
      String? path;
      Map<String, dynamic>? query;
      Object? skipAuthRefresh;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            path = options.path;
            query = Map<String, dynamic>.from(options.queryParameters);
            skipAuthRefresh = options.extra['skipAuthRefresh'];
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'items': [
                    {
                      'id': 'capadocia',
                      'name': 'Capadócia',
                      'country': 'Turquia',
                      'imageUrl': 'https://cdn.example/c.jpg',
                      'providerPlaceId': 'places/ChIJcapa',
                      'sortOrder': 0,
                      'active': true,
                    },
                  ],
                },
              ),
            );
          },
        ),
      );

      final repo = RemoteHomeContentRepository(dio: dio, destinationsLimit: 99);
      final items = await repo.fetchDestinations();

      expect(path, '/home/destinations');
      expect(query?['limit'], 50);
      expect(skipAuthRefresh, isTrue);
      expect(items, hasLength(1));
      expect(items.single.id, 'capadocia');
    });

    test('GET /home/destinations parses raw Core envelope', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, '/home/destinations');
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'timestamp': '2026-11-20T00:00:00.000Z',
                  'data': {
                    'items': [
                      {
                        'id': 'lisboa',
                        'name': 'Lisboa',
                        'country': 'Portugal',
                        'imageUrl': 'https://cdn.example/lisboa.jpg',
                        'providerPlaceId': 'places/ChIJlisboa',
                        'sortOrder': 0,
                        'active': true,
                      },
                    ],
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = RemoteHomeContentRepository(dio: dio);
      final items = await repo.fetchDestinations();
      expect(items.single.providerPlaceId, 'places/ChIJlisboa');
      expect(items.single.imageUrl, 'https://cdn.example/lisboa.jpg');
      expect(items.single.heroAssetPath, 'assets/destinations/lisboa.jpg');
      expect(items.single.cardAssetPath, 'assets/destinations/lisboa.jpg');
    });

    test(
      'remote destinations without a packaged JPEG keep empty asset paths',
      () {
        const remote = HomeDestination(
          id: 'santorini',
          name: 'Santorini',
          country: 'Grécia',
          imageUrl: 'https://cdn.example/santorini.jpg',
          cardImageUrl: 'https://cdn.example/santorini-card.jpg',
          providerPlaceId: 'places/santorini',
        );

        final attached = attachLocalDestinationAsset(remote);
        expect(attached.imageUrl, remote.imageUrl);
        expect(attached.cardImageUrl, remote.cardImageUrl);
        expect(attached.heroAssetPath, isEmpty);
        expect(attached.cardAssetPath, isEmpty);
      },
    );

    test('Capadócia uses the packaged balloon photo instead of the Core URL', () {
      const remote = HomeDestination(
        id: 'capadocia',
        name: 'Capadócia',
        country: 'Turquia',
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/8/89/Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG/1920px-Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG',
        cardImageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/8/89/Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG/960px-Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG',
        providerPlaceId: 'places/ChIJcapa',
      );

      final attached = attachLocalDestinationAsset(remote);
      expect(attached.imageUrl, isNull);
      expect(attached.cardImageUrl, isNull);
      expect(attached.heroAssetPath, 'assets/destinations/capadocia-wide.jpg');
      expect(attached.cardAssetPath, 'assets/destinations/capadocia.jpg');
      expect(attached.providerPlaceId, remote.providerPlaceId);
    });

    test('fetchDestinations propagates DioException', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionTimeout,
              ),
            );
          },
        ),
      );

      final repo = RemoteHomeContentRepository(dio: dio);
      expect(() => repo.fetchDestinations(), throwsA(isA<DioException>()));
    });

    test('resolveProfile maps null photoUrl from /users/me', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, '/users/me');
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'user': {
                    'id': 'usr_1',
                    'displayName': 'Gustavo Vieira',
                    'photoUrl': null,
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = RemoteHomeContentRepository(dio: dio);
      final profile = await repo.resolveProfile(
        isAuthenticated: true,
        userId: 'gustavo@2go.app',
      );

      expect(profile.hasPhoto, isFalse);
      expect(profile.initials, 'GV');
    });

    test(
      'resolveProfile ignores an unscoped photo from another login',
      () async {
        final file = File(
          '${Directory.systemTemp.path}/twogo-avatars/current.jpg',
        );
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync([1, 2, 3]);
        addTearDown(() {
          if (file.existsSync()) file.deleteSync();
        });

        final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'user': {
                      'id': 'usr_other',
                      'displayName': 'Outra Conta',
                      'photoUrl': null,
                    },
                  },
                ),
              );
            },
          ),
        );

        final repo = RemoteHomeContentRepository(dio: dio);
        final profile = await repo.resolveProfile(
          isAuthenticated: true,
          userId: 'other@2go.app',
        );

        expect(profile.hasPhoto, isFalse);
        expect(profile.initials, 'OC');
      },
    );

    test('resolveProfile versions the local photo of this account', () async {
      final file = File(
        '${Directory.systemTemp.path}/twogo-avatars/user-usr_home_owner.jpg',
      );
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync([1, 2, 3, 4]);
      addTearDown(() {
        if (file.existsSync()) file.deleteSync();
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://core.test'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'user': {
                    'id': 'usr_home_owner',
                    'displayName': 'Dono',
                    'photoUrl': null,
                  },
                },
              ),
            );
          },
        ),
      );

      final repo = RemoteHomeContentRepository(dio: dio);
      final profile = await repo.resolveProfile(
        isAuthenticated: true,
        userId: 'owner@2go.app',
      );

      expect(profile.photoUrl, contains('user-usr_home_owner.jpg?v='));
    });
  });

  group('FallbackHomeContentRepository', () {
    test('falls back to stub when remote fails', () async {
      final repo = FallbackHomeContentRepository(
        remote: _ThrowingHomeRepository(),
        fallback: LocalHomeContentRepository(forceInitialsOnly: true),
      );

      final destinations = await repo.fetchDestinations();
      expect(destinations.length, greaterThanOrEqualTo(10));

      final profile = await repo.resolveProfile(
        isAuthenticated: true,
        userId: 'ana@2go.app',
      );
      expect(profile.hasPhoto, isFalse);
      expect(profile.initials, 'AN');
    });
  });
}

class _ThrowingHomeRepository implements HomeContentRepository {
  @override
  Future<List<HomeDestination>> fetchDestinations() {
    return Future.error(Exception('staging down'));
  }

  @override
  Future<HomeProfile> resolveProfile({
    required bool isAuthenticated,
    String? userId,
  }) {
    return Future.error(Exception('staging down'));
  }

  @override
  Future<HomeCrmSnapshot> fetchCrmSnapshot({
    required bool isAuthenticated,
    String? userId,
  }) {
    return Future.error(Exception('staging down'));
  }
}
