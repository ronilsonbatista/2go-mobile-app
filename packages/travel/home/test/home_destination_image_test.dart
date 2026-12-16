import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_home/twogo_home.dart';

void main() {
  setUp(() {
    LocalHomeContentRepository.usePackageAssetPrefix = false;
  });

  tearDown(() {
    LocalHomeContentRepository.usePackageAssetPrefix = true;
  });

  testWidgets('failed remote URL falls back to the packaged destination JPEG', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HomeDestinationImage(
            imageUrl: 'https://example.invalid/lisboa-hero.jpg',
            fallbackImageUrl: 'https://example.invalid/lisboa-card.jpg',
            assetPath: 'assets/destinations/lisboa.jpg',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/destinations/lisboa.jpg',
      ),
      findsOneWidget,
    );
  });
}
