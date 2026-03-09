class AttackResponse {
  final bool success;
  final String text;
  final String? errorMessage;

  const AttackResponse._({
    required this.success,
    required this.text,
    this.errorMessage,
  });

  factory AttackResponse.ok(String text) {
    return AttackResponse._(success: true, text: text);
  }

  factory AttackResponse.error(String message) {
    return AttackResponse._(success: false, text: "", errorMessage: message);
  }
}
