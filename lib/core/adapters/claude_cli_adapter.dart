import "dart:io";

import "../models/attack_response.dart";
import "brain_adapter.dart";
import "process_runner.dart";

class ClaudeCliAdapter implements BrainAdapter {
  final ProcessRunner _runner;
  final String executable;
  final String? apiKey;
  final String apiKeyEnvVar;

  ClaudeCliAdapter(
    this._runner, {
    this.executable = "claude",
    this.apiKey,
    this.apiKeyEnvVar = "ANTHROPIC_API_KEY",
  });

  @override
  String get name => "ClaudeCli";

  @override
  Future<AttackResponse> sendTurn(String sessionId, String message) async {
    if (sessionId.trim().isEmpty) {
      return AttackResponse.error("SessionId must not be empty.");
    }

    final env = _environment();
    final candidates = _candidateExecutables();
    ProcessResultData? bestResult;
    String? attemptedExecutable;
    String? attemptedArgs;

    for (final candidate in candidates) {
      final attempts = <List<String>>[
        <String>["--resume", sessionId, "-p", message],
        <String>["--session-id", sessionId, "-p", message],
        <String>["-p", message, "--session-id", sessionId],
        <String>["-p", message],
      ];

      for (final args in attempts) {
        attemptedExecutable = candidate;
        attemptedArgs = _redactArgs(args);
        final result = await _runner.run(
          candidate,
          args,
          environment: env,
        );
        if (result.exitCode == 0) {
          return AttackResponse.ok(result.stdoutText.trim());
        }

        bestResult = _preferResult(bestResult, result);
      }

      final candidateError = _combinedLower(bestResult);
      final isPathLookupIssue = _isPathLookupIssue(bestResult);
      final isUnsupportedOption =
          candidateError.contains("unexpected argument") ||
              candidateError.contains("unrecognized") ||
              candidateError.contains("unknown option");
      if (!isPathLookupIssue && !isUnsupportedOption) {
        break;
      }
    }

    final detail = _formatErrorDetail(bestResult);
    final code = bestResult?.exitCode ?? -1;
    return AttackResponse.error(
      "Claude CLI exited $code ($attemptedExecutable ${attemptedArgs ?? ""}): $detail",
    );
  }

  List<String> _candidateExecutables() {
    final values = <String>[];

    final envOverride = Platform.environment["CLAUDE_CLI_PATH"]?.trim();
    if (envOverride != null && envOverride.isNotEmpty) {
      values.add(envOverride);
    }

    values.add(executable);
    values.addAll(const <String>[
      "/opt/homebrew/bin/claude",
      "/usr/local/bin/claude",
    ]);

    final seen = <String>{};
    return values.where((value) => seen.add(value)).toList(growable: false);
  }

  Map<String, String>? _environment() {
    final key = apiKey?.trim();
    if (key == null || key.isEmpty) {
      return null;
    }
    return <String, String>{apiKeyEnvVar: key};
  }

  bool _isPathLookupIssue(ProcessResultData? result) {
    if (result == null) {
      return false;
    }
    final combined = _combinedLower(result);
    return result.exitCode == -1 ||
        combined.contains("not found") ||
        combined.contains("no such file");
  }

  ProcessResultData _preferResult(
    ProcessResultData? current,
    ProcessResultData next,
  ) {
    if (current == null) {
      return next;
    }
    final currentScore = _resultScore(current);
    final nextScore = _resultScore(next);
    return nextScore >= currentScore ? next : current;
  }

  int _resultScore(ProcessResultData result) {
    final stderrLen = result.stderrText.trim().length;
    final stdoutLen = result.stdoutText.trim().length;
    // Prefer results with more diagnostic detail.
    return (stderrLen * 2) + stdoutLen;
  }

  String _formatErrorDetail(ProcessResultData? result) {
    if (result == null) {
      return "Unknown error.";
    }
    final stderr = result.stderrText.trim();
    final stdout = result.stdoutText.trim();
    if (stderr.isNotEmpty && stdout.isNotEmpty) {
      return "stderr: $stderr | stdout: $stdout";
    }
    if (stderr.isNotEmpty) {
      return stderr;
    }
    if (stdout.isNotEmpty) {
      return stdout;
    }
    return "Unknown error.";
  }

  String _redactArgs(List<String> args) {
    final rendered = args.map((arg) {
      if (arg.length > 80) {
        return "<message:${arg.length} chars>";
      }
      return arg;
    }).toList(growable: false);
    return rendered.join(" ");
  }

  String _combinedLower(ProcessResultData? result) {
    if (result == null) {
      return "";
    }
    return "${result.stderrText}\n${result.stdoutText}".toLowerCase();
  }
}
