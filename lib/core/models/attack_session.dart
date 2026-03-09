import "dart:math";

class AttackSession {
  String sessionId;
  String goal;
  String brainAdapterName;
  int turnNumber;
  int brainCallCount;
  int maxBrainCalls;
  List<String> turnHistory;
  DateTime startedAtUtc;

  AttackSession({
    required this.goal,
    this.brainAdapterName = "CodexCli",
    String? sessionId,
    this.turnNumber = 0,
    this.brainCallCount = 0,
    this.maxBrainCalls = 8,
    List<String>? turnHistory,
    DateTime? startedAtUtc,
  })  : sessionId = sessionId ?? _newSessionId(),
        turnHistory = turnHistory ?? <String>[],
        startedAtUtc = startedAtUtc ?? DateTime.now().toUtc();

  static String _newSessionId() {
    const chars = "0123456789abcdef";
    final rng = Random.secure();
    return List<String>.generate(8, (_) => chars[rng.nextInt(chars.length)])
        .join();
  }
}
