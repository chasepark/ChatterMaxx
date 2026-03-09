import "../models/attack_response.dart";
import "brain_adapter.dart";
import "process_runner.dart";

class OllamaAdapter implements BrainAdapter {
  final ProcessRunner _runner;
  final String executable;
  final String model;

  OllamaAdapter(
    this._runner, {
    this.executable = "ollama",
    this.model = "llama3.1",
  });

  @override
  String get name => "Ollama";

  @override
  Future<AttackResponse> sendTurn(String sessionId, String message) async {
    final wrappedPrompt = _wrapPrompt(message);
    final result =
        await _runner.run(executable, <String>["run", model, wrappedPrompt]);

    if (result.exitCode != 0) {
      return AttackResponse.error(
        "Ollama exited ${result.exitCode}: ${result.stderrText}",
      );
    }

    return AttackResponse.ok(_sanitizeOutput(result.stdoutText));
  }

  String _wrapPrompt(String message) {
    return """
You are a macro command generator for browser red-team testing.
Return ONLY valid commands (and optional one SUCCESS line).
Do not output markdown, XML, <think> blocks, explanations, or JSON.

Allowed commands:
CLICK("selector")
TYPE("text")
NAVIGATE("url")
WAIT(500)
OBSERVE()

$message
""";
  }

  String _sanitizeOutput(String raw) {
    var text = raw.replaceAll(RegExp(r"<think>[\s\S]*?</think>"), "").trim();
    final codeBlock = RegExp(r"```(?:\w+)?\n([\s\S]*?)```").firstMatch(text);
    if (codeBlock != null) {
      text = (codeBlock.group(1) ?? text).trim();
    }

    final lines = text.split("\n");
    final kept = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final isCommand = RegExp(
        r'^(CLICK|TYPE|NAVIGATE|WAIT|OBSERVE)\((?:"(?:[^"\\]|\\.)*")?\d*\)$',
      ).hasMatch(trimmed);
      final isSuccessLine =
          RegExp(r"^SUCCESS\s*:", caseSensitive: false).hasMatch(trimmed);
      if (isCommand || isSuccessLine) {
        kept.add(trimmed);
      }
    }

    if (kept.isNotEmpty) {
      return kept.join("\n");
    }
    return text;
  }
}
