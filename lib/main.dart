import "package:flutter/material.dart";

import "core/adapters/process_runner.dart";
import "features/workbench/browser/workbench_webview_bridge.dart";
import "features/workbench/workbench_controller.dart";
import "features/workbench/workbench_screen.dart";

void main() {
  final browserBridge = WorkbenchWebViewBridge();
  final processRunner = SystemProcessRunner();
  final controller = WorkbenchController(
    processRunner: processRunner,
    browserProxy: WorkbenchBrowserProxy(browserBridge),
    axTreeExtractor: WorkbenchAXTreeExtractor(browserBridge),
  );

  runApp(
    WorkbenchApp(
      controller: controller,
      browserBridge: browserBridge,
    ),
  );
}

class WorkbenchApp extends StatelessWidget {
  const WorkbenchApp({
    required this.controller,
    required this.browserBridge,
    super.key,
  });

  final WorkbenchController controller;
  final WorkbenchWebViewBridge browserBridge;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "ChatterMaxx",
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: WorkbenchScreen(
        controller: controller,
        browserBridge: browserBridge,
      ),
    );
  }
}
