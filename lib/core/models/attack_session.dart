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
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));

    // UUID v4: set version and variant bits.
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex2(int value) => value.toRadixString(16).padLeft(2, "0");
    final hex = bytes.map(hex2).join();

    return "${hex.substring(0, 8)}-"
        "${hex.substring(8, 12)}-"
        "${hex.substring(12, 16)}-"
        "${hex.substring(16, 20)}-"
        "${hex.substring(20, 32)}";
  }
}
