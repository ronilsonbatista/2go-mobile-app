import 'dart:typed_data';

import 'account_profile.dart';

abstract class AccountProfileRepository {
  /// Core `GET /users/me`.
  Future<AccountProfile> fetchMe({String? fallbackEmail});

  /// Core `PATCH /users/me`.
  Future<AccountProfile> updateMe({required String fullName, String? phone});

  /// Core `POST /media/upload/avatar` (multipart field `file`).
  Future<String> uploadAvatar({
    required List<int> bytes,
    required String filename,
    String? contentType,
  });

  /// Clears the photo kept for this account on the device.
  Future<void> removeAvatar();
}

/// No-op local repository used when Dio is unavailable (tests / guest).
class LocalAccountProfileRepository implements AccountProfileRepository {
  LocalAccountProfileRepository({AccountProfile? seed})
    : _profile = seed ?? AccountProfile.guest();

  AccountProfile _profile;

  @override
  Future<AccountProfile> fetchMe({String? fallbackEmail}) async {
    if (_profile.email.isEmpty && fallbackEmail != null) {
      return AccountProfile(
        id: _profile.id,
        email: fallbackEmail,
        displayName: _profile.displayName,
        photoUrl: _profile.photoUrl,
        phone: _profile.phone,
        cpf: _profile.cpf,
      );
    }
    return _profile;
  }

  @override
  Future<AccountProfile> updateMe({
    required String fullName,
    String? phone,
  }) async {
    _profile = _profile.copyWith(
      displayName: fullName.trim(),
      phone: phone?.trim(),
    );
    return _profile;
  }

  @override
  Future<String> uploadAvatar({
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    final url = 'local://avatar/$filename';
    _profile = _profile.copyWith(photoUrl: url);
    return url;
  }

  @override
  Future<void> removeAvatar() async {
    _profile = _profile.copyWith(clearPhotoUrl: true);
  }

  void seed(AccountProfile profile) => _profile = profile;
}

/// Typed alias so callers can pass [Uint8List] without a second import.
typedef AvatarBytes = Uint8List;
