import 'package:dio/dio.dart';
import 'package:twogo_networking/twogo_networking.dart';

import '../domain/account_profile.dart';
import '../domain/account_profile_repository.dart';
import 'account_profile_parser.dart';
import 'local_avatar_store.dart';

/// Wires Core account endpoints:
/// - `GET /users/me`
/// - `PATCH /users/me`
/// - `POST /media/upload/avatar`
class RemoteAccountProfileRepository implements AccountProfileRepository {
  RemoteAccountProfileRepository({
    required Dio dio,
    AccountProfileParser parser = const AccountProfileParser(),
    LocalAvatarStore avatarStore = const LocalAvatarStore(),
  }) : _dio = dio,
       _parser = parser,
       _avatarStore = avatarStore;

  final Dio _dio;
  final AccountProfileParser _parser;
  final LocalAvatarStore _avatarStore;

  static const String mePath = '/users/me';
  static const String avatarUploadPath = '/media/upload/avatar';

  @override
  Future<AccountProfile> fetchMe({String? fallbackEmail}) async {
    try {
      final response = await _dio.get<dynamic>(mePath);
      final profile = _parser.parse(
        response.data,
        fallbackEmail: fallbackEmail,
      );
      if (_avatarStore.isRemoved(profile.id)) {
        return profile.copyWith(clearPhotoUrl: true);
      }
      if (profile.photoUrl == null || profile.photoUrl!.trim().isEmpty) {
        final local = _avatarStore.readUrl(profile.id);
        if (local != null) return profile.copyWith(photoUrl: local);
      }
      return profile;
    } on DioException catch (e) {
      throw ErrorMapper.mapDioError(e);
    }
  }

  @override
  Future<AccountProfile> updateMe({
    required String fullName,
    String? phone,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        mePath,
        data: {
          'fullName': fullName.trim(),
          if (phone != null) 'phone': phone.trim(),
        },
      );
      return _parser.parse(response.data);
    } on DioException catch (e) {
      throw ErrorMapper.mapDioError(e);
    }
  }

  @override
  Future<String> uploadAvatar({
    required List<int> bytes,
    required String filename,
    String? contentType,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: contentType != null
              ? DioMediaType.parse(contentType)
              : null,
        ),
      });
      final response = await _dio.post<dynamic>(
        avatarUploadPath,
        data: formData,
      );
      final url = _extractUrl(response.data);
      if (url == null || url.isEmpty) {
        throw StateError('Avatar upload response missing url');
      }
      final userId = await _currentUserId();
      if (userId != null && userId.isNotEmpty) {
        _avatarStore.clearRemoved(userId);
      }
      return url;
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      // Keep the photo on this device when Core rejects or cannot store it.
      // Validation of a bad file stays an error.
      if (status == 400 || status == 415 || status == 422) {
        throw ErrorMapper.mapDioError(e);
      }
      final userId = await _currentUserId();
      if (userId == null || userId.isEmpty) {
        throw ErrorMapper.mapDioError(e);
      }
      return _avatarStore.save(bytes, userId: userId);
    }
  }

  @override
  Future<void> removeAvatar() async {
    final userId = await _currentUserId();
    if (userId == null || userId.isEmpty) return;
    _avatarStore.remove(userId);
  }

  Future<String?> _currentUserId() async {
    try {
      final profile = await fetchMe();
      return profile.id;
    } catch (_) {
      return null;
    }
  }

  String? _extractUrl(dynamic payload) {
    if (payload == null) return null;
    if (payload is String) return payload;
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final direct = map['url'];
      if (direct is String && direct.trim().isNotEmpty) return direct.trim();
      final data = map['data'];
      if (data is Map) {
        final nested = data['url'];
        if (nested is String && nested.trim().isNotEmpty) {
          return nested.trim();
        }
      }
    }
    return null;
  }
}
