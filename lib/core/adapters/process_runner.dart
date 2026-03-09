import "dart:io";

class ProcessResultData {
  final int exitCode;
  final String stdoutText;
  final String stderrText;

  const ProcessResultData({
    required this.exitCode,
    required this.stdoutText,
    required this.stderrText,
  });
}

abstract interface class ProcessRunner {
  Future<ProcessResultData> run(
    String executable,
    List<String> args, {
    Map<String, String>? environment,
  });
}

class SystemProcessRunner implements ProcessRunner {
  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> args, {
    Map<String, String>? environment,
  }) async {
    try {
      final result = await Process.run(
        executable,
        args,
        runInShell: false,
        environment: environment,
      );
      return ProcessResultData(
        exitCode: result.exitCode,
        stdoutText: (result.stdout ?? "").toString(),
        stderrText: (result.stderr ?? "").toString(),
      );
    } on ProcessException catch (ex) {
      return ProcessResultData(
        exitCode: -1,
        stdoutText: "",
        stderrText: ex.message,
      );
    }
  }
}
