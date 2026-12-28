import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_profile/src/account/presentation/widgets/profile_image.dart';

void main() {
  test('a rewritten local avatar does not reuse the previous image cache key', () {
    final first = profileImageProvider(
      'file:///tmp/twogo-avatars/user-owner.jpg?v=1-10',
    );
    final second = profileImageProvider(
      'file:///tmp/twogo-avatars/user-owner.jpg?v=2-12',
    );

    expect(first, isA<LocalAvatarImage>());
    expect(second, isA<LocalAvatarImage>());
    expect(first, isNot(second));
    expect(
      profileImageProvider('file:///tmp/twogo-avatars/user-owner.jpg?v=1-10'),
      first,
    );
  });
}
