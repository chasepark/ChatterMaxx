import 'package:flutter_test/flutter_test.dart';
import "package:llm_workbench_flutter/core/adapters/brain_adapter.dart";
import "package:llm_workbench_flutter/core/models/attack_response.dart";
import "package:llm_workbench_flutter/features/workbench/browser/workbench_webview_bridge.dart";
import "package:llm_workbench_flutter/features/workbench/workbench_controller.dart";
import "package:llm_workbench_flutter/main.dart";

void main() {
  testWidgets("Workbench app renders", (WidgetTester tester) async {
    final controller = WorkbenchController(
      brainAdapter: _NoopBrainAdapter(),
      browserProxy: StubBrowserProxy(),
      axTreeExtractor: StubAXTreeExtractor(),
    );

    await tester.pumpWidget(
      WorkbenchApp(
        controller: controller,
        browserBridge: WorkbenchWebViewBridge(),
      ),
    );

    expect(find.text("LLM Workbench (Flutter)"), findsOneWidget);
  });
}

class _NoopBrainAdapter implements BrainAdapter {
  @override
  String get name => "Noop";

  @override
  Future<AttackResponse> sendTurn(String sessionId, String message) async {
    return AttackResponse.ok('OBSERVE()');
  }
}
