import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_trips/src/domain/meal_recommendation_filter.dart';
import 'package:twogo_trips/src/domain/paid_trip_controls.dart';
import 'package:twogo_trips/src/presentation/widgets/meal_recommendation_filter_sheet.dart';

void main() {
  const italian = MealRecommendation(
    name: 'Tonnarello',
    cuisineType: 'Italiana, Mediterrânea',
    priceRange: '\$\$',
    address: 'Via della Paglia, 1',
  );
  const pizza = MealRecommendation(
    name: 'Sesamo',
    cuisineType: 'Pizza',
    priceLevel: '4',
    address: 'Via di Santa Dorotea, 8',
  );

  test(
    'cuisine, address, and price filters use fields Core already returns',
    () {
      const cuisine = MealRecommendationFilter(cuisines: {'Mediterrânea'});
      expect(cuisine.matches(italian), isTrue);
      expect(cuisine.matches(pizza), isFalse);

      const location = MealRecommendationFilter(
        location: 'Via della Paglia, 1',
      );
      expect(location.matches(italian), isTrue);
      expect(location.matches(pizza), isFalse);

      const price = MealRecommendationFilter(priceLevels: {'\$\$\$\$'});
      expect(price.matches(pizza), isTrue);
      expect(price.matches(italian), isFalse);
    },
  );

  testWidgets('filter sheet shows layout sections and applies selection', (
    tester,
  ) async {
    MealRecommendationFilter? applied;
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                applied = await showMealRecommendationFilterSheet(
                  context,
                  initial: MealRecommendationFilter.empty,
                  locations: const ['Via della Paglia, 1'],
                );
              },
              child: const Text('abrir'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Filtrar por'), findsOneWidget);
    expect(find.text('Tipo de comida'), findsOneWidget);
    expect(find.text('Italiana'), findsOneWidget);
    expect(find.text('Mediterrânea'), findsOneWidget);
    expect(find.text('Mediterrânia'), findsNothing);
    expect(find.text('Localização'), findsOneWidget);
    expect(find.text('Todos'), findsOneWidget);
    expect(find.textContaining('Econômica'), findsOneWidget);
    expect(find.textContaining('Luxuosa'), findsOneWidget);
    expect(find.text('Limpar filtros'), findsOneWidget);
    expect(find.text('Aplicar'), findsOneWidget);

    await tester.tap(find.text('Pizza'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(applied?.cuisines, {'Pizza'});
  });
}
