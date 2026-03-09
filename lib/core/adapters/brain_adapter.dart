import "../models/attack_response.dart";

abstract interface class BrainAdapter {
  String get name;
  Future<AttackResponse> sendTurn(String sessionId, String message);
}
