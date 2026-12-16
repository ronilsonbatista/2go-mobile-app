import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_authentication/twogo_authentication.dart';
import 'package:twogo_design_system/design_system.dart';

import 'authentication_golden_test.dart';

void main() {
  testWidgets('login back leaves the route when the stack cannot pop', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final bloc = AuthenticationBloc(
      requestOtpUseCase: RequestOtpUseCase(repository),
      verifyOtpUseCase: VerifyOtpUseCase(repository),
    );
    addTearDown(bloc.close);

    var exited = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: BlocProvider<AuthenticationBloc>.value(
          value: bloc,
          child: AuthenticationPage(onExit: () => exited = true),
        ),
      ),
    );

    await tester.tap(find.byIcon(TwoGoIcons.back));
    await tester.pump();

    expect(exited, isTrue);
  });
}
