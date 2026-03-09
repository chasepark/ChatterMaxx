enum StepStatus { pending, approved, rejected, executed, failed }

class AttackStep {
  final int turnNumber;
  final String rawLlmOutput;
  final String macroText;
  String? rejectionReason;
  StepStatus status;

  AttackStep({
    required this.turnNumber,
    required this.rawLlmOutput,
    required this.macroText,
    this.rejectionReason,
    this.status = StepStatus.pending,
  });
}
