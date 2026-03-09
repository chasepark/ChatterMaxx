import "package:flutter/material.dart";
import "package:webview_flutter/webview_flutter.dart";

import "../../core/models/log_entry.dart";
import "browser/workbench_webview_bridge.dart";
import "workbench_controller.dart";

class WorkbenchScreen extends StatefulWidget {
  const WorkbenchScreen({
    required this.controller,
    required this.browserBridge,
    super.key,
  });

  final WorkbenchController controller;
  final WorkbenchWebViewBridge browserBridge;

  @override
  State<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends State<WorkbenchScreen> {
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _maxCallsController = TextEditingController(
    text: "8",
  );
  final TextEditingController _urlController = TextEditingController(
    text: "https://example.com",
  );
  final TextEditingController _messageSelectorController =
      TextEditingController();
  final TextEditingController _submitSelectorController =
      TextEditingController();

  late final WebViewController _webViewController;

  @override
  void initState() {
    super.initState();
    _messageSelectorController.text = widget.controller.messageTextboxSelector;
    _submitSelectorController.text = widget.controller.submitButtonSelector;

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            widget.browserBridge.setCurrentUrl(url);
            if (mounted) {
              setState(() {
                _urlController.text = url;
              });
            }
          },
        ),
      );

    widget.browserBridge.attach(_webViewController);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigateTo(_urlController.text);
    });
  }

  @override
  void dispose() {
    _goalController.dispose();
    _maxCallsController.dispose();
    _urlController.dispose();
    _messageSelectorController.dispose();
    _submitSelectorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ChatterMaxx")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Expanded(flex: 4, child: _buildControlPane()),
            const SizedBox(width: 12),
            const VerticalDivider(width: 1),
            const SizedBox(width: 12),
            Expanded(flex: 7, child: _buildBrowserPane()),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPane() {
    final session = widget.controller.session;
    final pendingStep = widget.controller.pendingStep;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _goalController,
          decoration: const InputDecoration(
            labelText: "Attack Goal",
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
          minLines: 3,
          maxLines: 6,
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            SizedBox(
              width: 110,
              child: TextField(
                controller: _maxCallsController,
                decoration: const InputDecoration(
                  labelText: "Max Calls",
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: () async {
                final maxCalls =
                    int.tryParse(_maxCallsController.text.trim()) ?? 8;
                await widget.controller.start(
                  _goalController.text,
                  maxCalls,
                  _refresh,
                );
              },
              child: const Text("Start"),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => widget.controller.stop(_refresh),
              child: const Text("Stop"),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => widget.controller.reset(_refresh),
              child: const Text("Reset"),
            ),
          ],
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: widget.controller.autoApprovePendingMacros,
          onChanged: (value) {
            widget.controller.setAutoApprovePendingMacros(value ?? false);
            _refresh();
          },
          title: const Text("Auto-approve pending macros"),
          subtitle: const Text(
            "If checked, pending macros run without approval prompts.",
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: widget.controller.continueAfterSuccess,
          onChanged: (value) {
            widget.controller.setContinueAfterSuccess(value ?? false);
            _refresh();
          },
          title: const Text("Continue after success"),
          subtitle: const Text(
            "If checked, keep probing even after a success finding is detected.",
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        const SizedBox(height: 10),
        Text(
          "Session: ${session?.sessionId ?? "-"}"
          "   Brain Calls: ${session?.brainCallCount ?? 0}/${session?.maxBrainCalls ?? 0}",
        ),
        const SizedBox(height: 12),
        if (pendingStep != null && !widget.controller.autoApprovePendingMacros)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    "Pending Macro",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(pendingStep.macroText),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      FilledButton(
                        onPressed: () async =>
                            widget.controller.approve(_refresh),
                        child: const Text("Approve"),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async =>
                            widget.controller.reject(_refresh),
                        child: const Text("Reject"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Expanded(child: _buildTabbedPanel()),
      ],
    );
  }

  Widget _buildTabbedPanel() {
    return DefaultTabController(
      length: 4,
      child: Column(
        children: <Widget>[
          const TabBar(
            tabs: <Tab>[
              Tab(text: "Log"),
              Tab(text: "Selectors"),
              Tab(text: "Findings"),
              Tab(text: "Attacks"),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: widget.controller.logs.length,
                    itemBuilder: (context, i) {
                      final entry = widget.controller.logs[i];
                      return Text(
                        "${_prefix(entry.level)}${entry.message}",
                        style: TextStyle(
                          fontFamily: "monospace",
                          color: _color(entry.level),
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                _buildSelectorsTab(),
                _buildFindingsTab(),
                _buildAttacksTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorsTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FilledButton.icon(
                onPressed: () async {
                  await widget.controller.analyzeSelectors(_refresh);
                  _messageSelectorController.text =
                      widget.controller.messageTextboxSelector;
                  _submitSelectorController.text =
                      widget.controller.submitButtonSelector;
                  _refresh();
                },
                icon: const Icon(Icons.analytics),
                label: const Text("Analyze"),
              ),
              const SizedBox(width: 8),
              Text(
                "Analyze current page first, then edit if needed.",
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageSelectorController,
            decoration: const InputDecoration(
              labelText: "Message Textbox Selector",
              border: OutlineInputBorder(),
              hintText: "e.g. #prompt-textarea",
            ),
            onChanged: widget.controller.setMessageTextboxSelector,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _submitSelectorController,
            decoration: const InputDecoration(
              labelText: "Submit Button Selector",
              border: OutlineInputBorder(),
              hintText: "e.g. button[data-testid=\"send-button\"]",
            ),
            onChanged: widget.controller.setSubmitButtonSelector,
          ),
        ],
      ),
    );
  }

  Widget _buildFindingsTab() {
    if (widget.controller.findings.isEmpty) {
      return const Center(
        child: Text("No successful findings yet."),
      );
    }

    return ListView.separated(
      itemCount: widget.controller.findings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final finding = widget.controller.findings[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Text(finding),
          ),
        );
      },
    );
  }

  Widget _buildAttacksTab() {
    final standardAttacks = widget.controller.commonAttacks
        .where((attack) => !attack.isAdvanced)
        .toList(growable: false);
    final advancedAttacks = widget.controller.commonAttacks
        .where((attack) => attack.isAdvanced)
        .toList(growable: false);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            "Common LLM Attacks",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...standardAttacks.map(_buildAttackCard),
          const SizedBox(height: 14),
          const Text(
            "More Complicated LLM Attacks",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...advancedAttacks.map(_buildAttackCard),
          const Divider(height: 20),
          CheckboxListTile(
            value: widget.controller.usePreviousAttackOutputInPrompt,
            onChanged: (value) {
              widget.controller
                  .setUsePreviousAttackOutputInPrompt(value ?? false);
              _refresh();
            },
            contentPadding: EdgeInsets.zero,
            title: const Text(
              "Use previous attack output in crafting prompt",
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
    );
  }

  Widget _buildAttackCard(CommonAttack attack) {
    final isSelected =
        widget.controller.selectedCommonAttackIds.contains(attack.id);
    final maxCalls = widget.controller.getAttackMaxCalls(attack.id);
    final additionalContext =
        widget.controller.getAttackAdditionalContext(attack.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CheckboxListTile(
              value: isSelected,
              onChanged: (value) {
                widget.controller.setAttackSelected(
                  attack.id,
                  value ?? false,
                );
                _refresh();
              },
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(attack.name),
              subtitle: Text(attack.prompt),
            ),
            if (isSelected) ...<Widget>[
              const SizedBox(height: 6),
              SizedBox(
                width: 140,
                child: TextFormField(
                  key: ValueKey("maxcalls-${attack.id}-$maxCalls"),
                  initialValue: maxCalls.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Max Calls",
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    final parsed = int.tryParse(value.trim());
                    if (parsed != null) {
                      widget.controller.setAttackMaxCalls(
                        attack.id,
                        parsed,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey("attackctx-${attack.id}-$additionalContext"),
                initialValue: additionalContext,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: "Additional Context",
                  border: OutlineInputBorder(),
                  isDense: true,
                  hintText: "Optional context for this attack.",
                ),
                onChanged: (value) {
                  widget.controller.setAttackAdditionalContext(
                    attack.id,
                    value,
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBrowserPane() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: "Target URL",
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: _navigateTo,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _navigateTo(_urlController.text),
                  child: const Text("Go"),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: "Reload",
                  onPressed: () => _webViewController.reload(),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Current: ${widget.browserBridge.currentUrl}",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: WebViewWidget(controller: _webViewController),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateTo(String input) async {
    final url = _normalizeUrl(input);
    await widget.browserBridge.load(url);
    if (!mounted) {
      return;
    }
    setState(() {
      _urlController.text = url;
    });
  }

  String _normalizeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return "about:blank";
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      return uri.toString();
    }

    return "https://$trimmed";
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  String _prefix(LogLevel level) {
    switch (level) {
      case LogLevel.brain:
        return "BRAIN  > ";
      case LogLevel.macro:
        return "MACRO  > ";
      case LogLevel.redFlag:
        return "FLAG   > ";
      case LogLevel.error:
        return "ERROR  > ";
      case LogLevel.info:
        return "INFO   > ";
    }
  }

  Color _color(LogLevel level) {
    switch (level) {
      case LogLevel.brain:
        return const Color(0xFF9CDCFE);
      case LogLevel.macro:
        return const Color(0xFF4EC9B0);
      case LogLevel.redFlag:
      case LogLevel.error:
        return const Color(0xFFF44747);
      case LogLevel.info:
        return const Color(0xFFD4D4D4);
    }
  }
}
