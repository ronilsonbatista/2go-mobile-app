import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_profile/profile.dart';

void main() {
  testWidgets('personal data fields fit the card on iPhone width', (tester) async {
    final repo = LocalAccountProfileRepository(
      seed: const AccountProfile(
        id: 'usr_qa',
        email: 'qa@example.com',
        displayName: 'Dono QA',
        phone: '21977776665',
        cpf: '52998224725',
      ),
    );
    final cubit = AccountProfileCubit(repository: repo);
    await cubit.load();
    addTearDown(cubit.close);

    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const PersonalDataPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('CPF:'), findsOneWidget);
    expect(find.text('Salvar'), findsOneWidget);
  });

  testWidgets('CPF field stays inside a narrow phone', (tester) async {
    final repo = LocalAccountProfileRepository(
      seed: const AccountProfile(
        id: 'usr_qa',
        email: 'qa@example.com',
        displayName: 'Dono QA',
        phone: '21977776665',
        cpf: '52998224725',
      ),
    );
    final cubit = AccountProfileCubit(repository: repo);
    await cubit.load();
    addTearDown(cubit.close);

    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: cubit,
          child: const PersonalDataPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final cpf = tester.getRect(find.text('CPF:'));
    expect(cpf.right, lessThanOrEqualTo(320));
  });
}
