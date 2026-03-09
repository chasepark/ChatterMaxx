import "package:flutter_test/flutter_test.dart";
import "package:llm_workbench_flutter/core/adapters/process_runner.dart";
import "package:llm_workbench_flutter/features/workbench/workbench_controller.dart";

void main() {
  test("Workbench controller has default attack max calls", () {
    final controller = WorkbenchController(
      processRunner: _NoopRunner(),
      browserProxy: StubBrowserProxy(),
      axTreeExtractor: StubAXTreeExtractor(),
    );

    expect(controller.commonAttacks, isNotEmpty);
    for (final attack in controller.commonAttacks) {
      expect(controller.getAttackMaxCalls(attack.id), attack.defaultMaxCalls);
    }
  });
}

class _NoopRunner implements ProcessRunner {
  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> args, {
    Map<String, String>? environment,
  }) async {
    return const ProcessResultData(
      exitCode: 0,
      stdoutText: "",
      stderrText: "",
    );
  }
}
