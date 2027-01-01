import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_profile/profile.dart';

void main() {
  Future<AccountProfileCubit> pumpHub(
    WidgetTester tester, {
    Future<void> Function()? onLogout,
  }) async {
    final repo = LocalAccountProfileRepository(
      seed: const AccountProfile(
        id: 'usr_qa',
        email: 'qa@example.com',
        displayName: 'Dono QA',
      ),
    );
    final cubit = AccountProfileCubit(repository: repo);
    addTearDown(cubit.close);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: BlocProvider.value(
          value: cubit,
          child: ProfileHubPage(
            onBack: () {},
            onPersonalData: () {},
            onSavedCards: () {},
            onExpiredItineraries: () {},
            onCropPhoto: (_) {},
            onHelp: () {},
            onLogout: onLogout,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('Seu perfil shows Sair when logout is wired', (tester) async {
    await pumpHub(tester, onLogout: () async {});

    expect(find.text('Seu perfil'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Cartões salvos'), findsOneWidget);
    expect(find.text('Roteiros expirados'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(find.text('Precisa de ajuda?'), findsOneWidget);
  });

  testWidgets('tapping Sair runs the logout callback', (tester) async {
    var loggedOut = false;
    await pumpHub(
      tester,
      onLogout: () async {
        loggedOut = true;
      },
    );

    await tester.ensureVisible(find.text('Sair'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();

    expect(loggedOut, isTrue);
  });

  testWidgets('Sair stays hidden when logout is not provided', (tester) async {
    await pumpHub(tester);

    expect(find.text('Sair'), findsNothing);
    expect(find.text('Precisa de ajuda?'), findsOneWidget);
  });
}
