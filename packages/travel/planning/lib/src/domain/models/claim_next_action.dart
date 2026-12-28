/// Caminho depois do claim.
///
/// O roteiro já está na conta. O checkout continua disponível pelo banner
/// de desbloqueio; o dia 2 segue na fronteira de pagamento.
String claimNavigationPath({
  required String tripId,
  required String? nextAction,
}) {
  final query = 'tripId=${Uri.encodeQueryComponent(tripId)}';
  return '/app/trips?$query';
}
