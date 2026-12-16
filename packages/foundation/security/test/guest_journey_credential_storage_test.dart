import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twogo_security/twogo_security.dart';

/// Fake that always throws Keychain -34018 (errSecMissingEntitlement).
class _ThrowingSecureStorage extends FlutterSecureStorage {
  _ThrowingSecureStorage() : super();

  static final PlatformException missingEntitlement = PlatformException(
    code: 'Unexpected security result code',
    message: 'Code: -34018, Message: A required entitlement isn\'t present.',
    details: -34018,
  );

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw missingEntitlement;
  }

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw missingEntitlement;
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw missingEntitlement;
  }

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw missingEntitlement;
  }
}

/// Write appears to succeed; subsequent reads return null (flaky Keychain).
class _WriteOkReadEmptySecureStorage extends FlutterSecureStorage {
  _WriteOkReadEmptySecureStorage() : super();

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      null;

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GuestJourneyCredentialStorageImpl Keychain -34018 fallback', () {
    late GuestJourneyCredentialStorageImpl storage;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      storage = GuestJourneyCredentialStorageImpl(
        storage: _ThrowingSecureStorage(),
        prefs: prefs,
      );
    });

    test('save + read keeps guest token in memory when Keychain rejects', () async {
      await storage.saveGuestToken(
        journeyId: 'journey-1',
        guestToken: 'guest-secret',
      );

      expect(await storage.readGuestToken('journey-1'), 'guest-secret');
    });

    test(
      'write-through memory survives Keychain write success then empty read',
      () async {
        // Simulates unsigned sim where write() does not throw but read() later
        // returns null — previous impl cleared memory on write "success".
        final flaky = _WriteOkReadEmptySecureStorage();
        final storage = GuestJourneyCredentialStorageImpl(
          storage: flaky,
          prefs: prefs,
        );

        await storage.saveGuestToken(
          journeyId: 'journey-1',
          guestToken: 'guest-secret',
        );

        expect(await storage.readGuestToken('journey-1'), 'guest-secret');
      },
    );

    test('clearGuestToken drops memory fallback', () async {
      await storage.saveGuestToken(
        journeyId: 'journey-1',
        guestToken: 'guest-secret',
      );
      await storage.clearGuestToken('journey-1');

      expect(await storage.readGuestToken('journey-1'), isNull);
    });

    test(
      'relaunch reads durable fallback when Keychain write did not stick',
      () async {
        final flaky = _WriteOkReadEmptySecureStorage();
        final writer = GuestJourneyCredentialStorageImpl(
          storage: flaky,
          prefs: prefs,
        );
        await writer.saveGuestToken(
          journeyId: 'journey-1',
          guestToken: 'guest-secret',
        );

        final relaunched = GuestJourneyCredentialStorageImpl(
          storage: flaky,
          prefs: prefs,
        );
        expect(await relaunched.readGuestToken('journey-1'), 'guest-secret');
      },
    );

    test('clearAllGuestTokens drops all memory fallbacks', () async {
      await storage.saveGuestToken(
        journeyId: 'journey-1',
        guestToken: 'a',
      );
      await storage.saveGuestToken(
        journeyId: 'journey-2',
        guestToken: 'b',
      );
      await storage.clearAllGuestTokens();

      expect(await storage.readGuestToken('journey-1'), isNull);
      expect(await storage.readGuestToken('journey-2'), isNull);
    });

    test('clearGuestToken drops durable fallback', () async {
      final flaky = _WriteOkReadEmptySecureStorage();
      final writer = GuestJourneyCredentialStorageImpl(
        storage: flaky,
        prefs: prefs,
      );
      await writer.saveGuestToken(
        journeyId: 'journey-1',
        guestToken: 'guest-secret',
      );
      await writer.clearGuestToken('journey-1');

      final relaunched = GuestJourneyCredentialStorageImpl(
        storage: flaky,
        prefs: prefs,
      );
      expect(await relaunched.readGuestToken('journey-1'), isNull);
    });
  });

  group('TwogoSecureStorageOptions', () {
    test('exposes shared Android encrypted prefs + iOS first_unlock', () {
      expect(
        TwogoSecureStorageOptions.android.params['encryptedSharedPreferences'],
        'true',
      );
      expect(
        TwogoSecureStorageOptions.ios.params['accessibility'],
        'first_unlock',
      );
    });
  });
}
