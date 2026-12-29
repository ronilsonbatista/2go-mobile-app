import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_trips/trips.dart';

class _RecordingShareClient extends TripShareApiClient {
  _RecordingShareClient() : super(Dio());

  int listCalls = 0;
  Object? inviteError;
  Object? resendError;
  final List<TripParticipant> participants = [];

  @override
  Future<List<TripParticipant>> listParticipants(String tripId) async {
    listCalls++;
    if (participants.isEmpty && inviteError == null && resendError == null) {
      throw StateError('preview share must not call participants');
    }
    return participants;
  }

  @override
  Future<TripInviteResult> inviteParticipant(
    String tripId, {
    required String email,
  }) async {
    final error = inviteError;
    if (error != null) throw error;
    return TripInviteResult.fromJson({
      'message': 'Convite enviado com sucesso',
      'participantId': 'p-new',
    });
  }

  @override
  Future<void> resendParticipant(String tripId, String participantId) async {
    final error = resendError;
    if (error != null) throw error;
  }
}

void main() {
  testWidgets('guest preview share shows the destination without participants', (
    tester,
  ) async {
    final client = _RecordingShareClient();

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: TripSharePage(
          tripId: 'journey-preview',
          apiClient: client,
          destinationName: 'Lisboa',
          allowParticipantInvites: false,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Lisboa'), findsOneWidget);
    expect(
      find.text(
        'O convite de participantes fica disponível depois que o roteiro estiver na sua conta.',
      ),
      findsOneWidget,
    );
    expect(find.text('Não foi possível carregar os viajantes.'), findsNothing);
    expect(client.listCalls, 0);
  });

  testWidgets('saved trip invite refused by the cap shows the Core error', (
    tester,
  ) async {
    const coreMessage =
        'O roteiro aceita no máximo 8 pessoas, contando o dono e os convidados.';
    final client = _RecordingShareClient()
      ..inviteError = const UnknownFailure(
        message: coreMessage,
        code: 'TRIP_CAPACITY_EXCEEDED',
        statusCode: 409,
      );

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: TripSharePage(
          tripId: 'trip-1',
          apiClient: client,
          destinationName: 'Roma',
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Adicionar viajantes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField).at(0), 'Ana');
    await tester.enterText(find.byType(TextField).at(1), 'ana@example.com');
    await tester.pump();
    await tester.tap(find.text('Enviar roteiro'));
    await tester.pump();
    await tester.pump();

    expect(find.text(coreMessage), findsWidgets);
    expect(find.text('Roteiro enviado!'), findsNothing);
    expect(find.text('Enviar roteiro'), findsOneWidget);
  });

  testWidgets('saved trip resend shows the Core error and no success toast', (
    tester,
  ) async {
    const coreMessage = 'Cannot POST /trips/trip-1/participants/p-1/resend';
    final client = _RecordingShareClient()
      ..participants.add(
        const TripParticipant(
          id: 'p-1',
          tripId: 'trip-1',
          email: 'ana@example.com',
        ),
      )
      ..resendError = const UnknownFailure(
        message: coreMessage,
        statusCode: 404,
      );

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: TripSharePage(
          tripId: 'trip-1',
          apiClient: client,
          destinationName: 'Roma',
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('ana'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Reenviar roteiro'));
    await tester.pump();
    await tester.pump();

    expect(find.text(coreMessage), findsWidgets);
    expect(find.text('Roteiro enviado!'), findsNothing);
    expect(find.text('Reenviar roteiro'), findsOneWidget);
  });
}
