import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../contracts/guest_journey_credential_storage.dart';
import 'secure_storage_options.dart';

class GuestJourneyCredentialStorageImpl
    implements GuestJourneyCredentialStorage {
  static const String _keyPrefix = '2go_guest_journey_token_';
  static const String _fallbackPrefix = '2go_guest_journey_token_fallback_';

  final FlutterSecureStorage _storage;
  final SharedPreferences? _prefs;

  /// In-process fallback when Keychain rejects writes (Simulator -34018 /
  /// missing keychain-access-groups entitlement under unsigned Debug builds).
  /// Keeps guest finalize usable for the current session even if Keychain is down.
  final Map<String, String> _memoryFallback = {};

  GuestJourneyCredentialStorageImpl({
    FlutterSecureStorage? storage,
    SharedPreferences? prefs,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: TwogoSecureStorageOptions.android,
             iOptions: TwogoSecureStorageOptions.ios,
           ),
       _prefs = prefs;

  String _storageKey(String journeyId) => '$_keyPrefix$journeyId';

  String _fallbackKey(String journeyId) => '$_fallbackPrefix$journeyId';

  Future<SharedPreferences> _preferences() async {
    final prefs = _prefs;
    if (prefs != null) return prefs;
    return SharedPreferences.getInstance();
  }

  Future<void> _writeDurableFallback(String journeyId, String guestToken) async {
    final prefs = await _preferences();
    await prefs.setString(_fallbackKey(journeyId), guestToken);
  }

  Future<String?> _readDurableFallback(String journeyId) async {
    final prefs = await _preferences();
    final token = prefs.getString(_fallbackKey(journeyId))?.trim();
    if (token == null || token.isEmpty) return null;
    return token;
  }

  Future<void> _clearDurableFallback(String journeyId) async {
    final prefs = await _preferences();
    await prefs.remove(_fallbackKey(journeyId));
  }

  @override
  Future<void> saveGuestToken({
    required String journeyId,
    required String guestToken,
  }) async {
    final key = _storageKey(journeyId);
    // Always keep an in-process copy. Unsigned Simulator Keychain can report a
    // successful write and later return null / -34018 on read; clearing memory
    // on "success" dropped the only usable guest token mid-session (Unlock →
    // claim).
    _memoryFallback[key] = guestToken;

    var keychainHoldsToken = false;
    try {
      await _storage.write(key: key, value: guestToken);
      final readBack = await _storage.read(key: key);
      keychainHoldsToken = readBack == guestToken;
    } on PlatformException {
      // errSecMissingEntitlement (-34018) on unsigned Simulator builds.
      keychainHoldsToken = false;
    }

    // Keychain is the durable store when the read-back matches. Otherwise keep
    // a relaunch-safe copy so the planning draft is not restored without it.
    if (keychainHoldsToken) {
      await _clearDurableFallback(journeyId);
    } else {
      await _writeDurableFallback(journeyId, guestToken);
    }
  }

  @override
  Future<String?> readGuestToken(String journeyId) async {
    final key = _storageKey(journeyId);
    final fallback = _memoryFallback[key];
    if (fallback != null && fallback.isNotEmpty) {
      return fallback;
    }
    try {
      final token = await _storage.read(key: key);
      if (token != null && token.isNotEmpty) {
        _memoryFallback[key] = token;
        return token;
      }
    } on PlatformException {
      // No Keychain; memory already checked above.
    }

    final durable = await _readDurableFallback(journeyId);
    if (durable != null) {
      _memoryFallback[key] = durable;
      return durable;
    }
    return null;
  }

  @override
  Future<void> clearGuestToken(String journeyId) async {
    final key = _storageKey(journeyId);
    _memoryFallback.remove(key);
    try {
      await _storage.delete(key: key);
    } on PlatformException {
      // Best-effort — memory cache already cleared.
    }
    await _clearDurableFallback(journeyId);
  }

  @override
  Future<void> clearAllGuestTokens() async {
    final memoryKeys = _memoryFallback.keys
        .where((key) => key.startsWith(_keyPrefix))
        .toList(growable: false);
    for (final key in memoryKeys) {
      _memoryFallback.remove(key);
    }

    try {
      final allKeys = await _storage.readAll();
      for (final key in allKeys.keys) {
        if (key.startsWith(_keyPrefix)) {
          await _storage.delete(key: key);
        }
      }
    } on PlatformException {
      // Best-effort clear when Keychain entitlement is missing.
    }

    final prefs = await _preferences();
    final fallbackKeys = prefs
        .getKeys()
        .where((key) => key.startsWith(_fallbackPrefix))
        .toList(growable: false);
    for (final key in fallbackKeys) {
      await prefs.remove(key);
    }
  }
}
