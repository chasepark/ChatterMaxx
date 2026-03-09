import "dart:io";

import "../models/attack_response.dart";
import "brain_adapter.dart";
import "process_runner.dart";

class CodexCliAdapter implements BrainAdapter {
  final ProcessRunner _runner;
  final String executable;
  final String? apiKey;
  final String apiKeyEnvVar;

  CodexCliAdapter(
    this._runner, {
    this.executable = "codex",
    this.apiKey,
    this.apiKeyEnvVar = "OPENAI_API_KEY",
  });

  @override
  String get name => "CodexCli";

  @override
  Future<AttackResponse> sendTurn(String sessionId, String message) async {
    if (sessionId.trim().isEmpty) {
      return AttackResponse.error("SessionId must not be empty.");
    }

    final candidates = _candidateExecutables();
    final env = _environment();
    ProcessResultData? bestResult;
    String? attempted;

    for (final candidate in candidates) {
      attempted = candidate;
      final result = await _runTurnWithCompat(
        candidate,
        sessionId,
        message,
        env,
      );
      if (result.exitCode == 0) {
        return AttackResponse.ok(result.stdoutText.trim());
      }

      bestResult = result;

      final err = result.stderrText.toLowerCase();
      final isNotFound =
          err.contains("not found") || err.contains("no such file");
      final isPathLookupIssue = result.exitCode == -1 || isNotFound;
      if (!isPathLookupIssue) {
        break;
      }
    }

    final detail = (bestResult?.stderrText.trim().isEmpty ?? true)
        ? "Unknown error."
        : bestResult!.stderrText.trim();
    final code = bestResult?.exitCode ?? -1;
    return AttackResponse.error(
      "Codex CLI exited $code ($attempted): $detail",
    );
  }

  List<String> _candidateExecutables() {
    final values = <String>[];

    final envOverride = Platform.environment["CODEX_CLI_PATH"]?.trim();
    if (envOverride != null && envOverride.isNotEmpty) {
      values.add(envOverride);
    }

    values.add(executable);
    values.addAll(const <String>[
      "/opt/homebrew/bin/codex",
      "/usr/local/bin/codex",
    ]);

    final seen = <String>{};
    return values.where((value) => seen.add(value)).toList(growable: false);
  }

  Future<ProcessResultData> _runTurnWithCompat(
    String executablePath,
    String sessionId,
    String message,
    Map<String, String>? environment,
  ) async {
    final resumeArgs = <String>["exec", "resume", sessionId, message];
    final resumeResult = await _runner.run(
      executablePath,
      resumeArgs,
      environment: environment,
    );
    if (resumeResult.exitCode == 0) {
      return resumeResult;
    }

    final combinedError =
        "${resumeResult.stderrText}\n${resumeResult.stdoutText}".toLowerCase();
    final unsupportedResume = combinedError.contains("unexpected argument") ||
        combinedError.contains("unrecognized option") ||
        combinedError.contains("unknown option") ||
        combinedError.contains("found argument '--resume'") ||
        combinedError.contains("could not find session") ||
        combinedError.contains("no session");
    if (!unsupportedResume) {
      return resumeResult;
    }

    // Compatibility fallback for newer/older CLI variants where explicit resume
    // by id is unavailable. The orchestrator still carries recent turn history.
    final freshArgs = <String>["exec", message];
    return _runner.run(
      executablePath,
      freshArgs,
      environment: environment,
    );
  }

  Map<String, String>? _environment() {
    final key = apiKey?.trim();
    if (key == null || key.isEmpty) {
      return null;
    }
    return <String, String>{apiKeyEnvVar: key};
  }
}
