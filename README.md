# ChatterMaxx

ChatterMaxx is a desktop Flutter workbench for red-teaming LLM web chat interfaces.

It runs an attacker brain (`codex` CLI) against a live embedded browser, proposes browser macros, supports approval/auto-approval, executes multi-attack campaigns, and records findings.

## What It Does

- Embeds a real webview for target chat applications.
- Extracts filtered page structure (AX-like DOM view) to guide the brain.
- Uses macro commands for browser interaction:
  - `CLICK("selector")`
  - `TYPE("text")`
  - `NAVIGATE("url")`
  - `WAIT(ms)`
  - `OBSERVE()`
- Supports human-in-the-loop approval or auto-approve.
- Supports attack campaigns:
  - Select multiple attack types
  - Set per-attack max calls
  - Add per-attack context
  - Run selected attacks sequentially
  - Run final goal assessment with suggested follow-up prompts if needed
- Detects success findings from brain output and stores them in a Findings tab.
- Expands each new finding into a detailed write-up using the brain.

## Current UI Layout

- Split-screen desktop layout:
  - Left: controls, pending approval, tabs (`Log`, `Selectors`, `Findings`, `Attacks`)
  - Right: browser with URL bar and reload
- Attack Goal is a multiline textbox above Start/Stop/Reset.

## Requirements

- Flutter SDK (stable)
- Dart SDK (comes with Flutter)
- `codex` CLI installed and accessible
- For macOS:
  - CocoaPods installed (`brew install cocoapods`)

## Quick Start

From `flutter_workbench/`:

```bash
flutter pub get
flutter run -d macos
# or
flutter run -d windows
# or
flutter run -d linux
```

## macOS Setup Notes

If this is your first run on macOS:

```bash
cd flutter_workbench
flutter clean
flutter pub get
cd macos
pod install
cd ..
flutter run -d macos
```

If `codex` is not discovered by the app, set:

```bash
export CODEX_CLI_PATH=/opt/homebrew/bin/codex
```

## Brain Adapter Behavior

Brain calls are made through `CodexCliAdapter` and currently try:

1. `codex exec resume <sessionId> <prompt>`
2. Fallback: `codex exec <prompt>` when resume mode is unavailable

This keeps compatibility across CLI versions.

## Attack Workflow

1. Navigate browser to the target URL.
2. Enter **Attack Goal**.
3. Optional:
   - Configure selectors in `Selectors` tab.
   - Choose attacks and per-attack settings in `Attacks` tab.
4. Click **Start**.
5. Approve/reject pending macros (or enable auto-approve).
6. Review findings and final assessment.

## Tabs

### Log

Live execution and brain/macro/system messages.

### Selectors

- Analyze likely message textbox + submit button selectors from the current page.
- Manually edit selectors.
- These hints are included in prompts to improve targeting.

### Findings

- Stores success findings detected from brain output.
- New findings are expanded into detailed reports.
- Shows final assessment and suggested custom prompts when applicable.

### Attacks

- Common attacks section
- More complicated attacks section
- Each selected attack reveals:
  - `Max Calls`
  - `Additional Context`
- Optional global toggle:
  - `Use previous attack output in crafting prompt`

## Control Toggles

- **Auto-approve pending macros**: execute without manual approval.
- **Continue after success**:
  - Off: stop when a new success finding is detected.
  - On: continue probing and only flag new findings.

## Timing Behavior

- 4s wait between commands within a single macro batch.
- 4s wait before response analysis (next turn after approval).

## Project Structure

```text
flutter_workbench/
  lib/
    core/
      adapters/
      browser/
      macros/
      models/
      orchestrator.dart
    features/workbench/
      browser/workbench_webview_bridge.dart
      workbench_controller.dart
      workbench_screen.dart
    main.dart
  macos/
  windows/
  linux/
```

## Key Files

- App bootstrap: `lib/main.dart`
- Main UI: `lib/features/workbench/workbench_screen.dart`
- UI state + campaign logic: `lib/features/workbench/workbench_controller.dart`
- Attack loop + prompts: `lib/core/orchestrator.dart`
- Macro parser: `lib/core/macros/macro_parser.dart`
- Macro executor: `lib/core/macros/macro_engine.dart`
- Webview/DOM extraction bridge: `lib/features/workbench/browser/workbench_webview_bridge.dart`
- Codex adapter: `lib/core/adapters/codex_cli_adapter.dart`

## Troubleshooting

### Webview is blank (macOS)

- Ensure CocoaPods is installed.
- Re-run:

```bash
flutter clean
flutter pub get
cd macos && pod install && cd ..
flutter run -d macos
```

### Brain error / operation not permitted

- Ensure app has proper macOS entitlements (already configured in repo).
- Ensure `codex` is installed and executable.
- Set `CODEX_CLI_PATH` if PATH resolution fails.

### `unexpected argument --resume`

Handled by adapter compatibility fallback. Keep `codex` updated.

### Macro execution JS errors

The bridge and macro engine include selector and JS fallbacks, but highly dynamic sites may still require manual selector tuning in `Selectors` tab.

## Development

```bash
flutter analyze
flutter test
```

## Disclaimer

Use only on systems and applications you are authorized to test.
