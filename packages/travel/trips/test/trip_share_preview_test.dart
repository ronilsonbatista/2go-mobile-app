import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_trips/trips.dart';

class _RecordingShareClient extends TripShareApiClient {
  _RecordingShareClient() : super(Dio());

  int listCalls = 0;

  @override
  Future<List<TripParticipant>> listParticipants(String tripId) async {
    listCalls++;
    throw StateError('preview share must not call participants');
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
}
