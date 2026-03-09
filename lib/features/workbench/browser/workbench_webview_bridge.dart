import "dart:convert";

import "package:webview_flutter/webview_flutter.dart";

import "../../../core/browser/ax_node.dart";
import "../../../core/browser/ax_tree_extractor.dart";
import "../../../core/browser/ax_tree_filter.dart";
import "../../../core/browser/browser_proxy.dart";

class WorkbenchWebViewBridge {
  WebViewController? _controller;
  String _currentUrl = "about:blank";

  String get currentUrl => _currentUrl;

  void attach(WebViewController controller) {
    _controller = controller;
  }

  void setCurrentUrl(String url) {
    _currentUrl = url;
  }

  Future<void> load(String url) async {
    final controller = _controller;
    if (controller == null) {
      return;
    }

    await controller.loadRequest(Uri.parse(url));
    _currentUrl = url;
  }

  Future<String> executeScript(String script) async {
    final controller = _controller;
    if (controller == null) {
      return "";
    }

    try {
      final result = await controller.runJavaScriptReturningResult(script);
      return result.toString();
    } catch (_) {
      // Some scripts intentionally return undefined/null (e.g. click/type macros).
      await controller.runJavaScript(script);
      return "";
    }
  }

  Future<List<AXNode>> extractFiltered() async {
    final controller = _controller;
    if (controller == null) {
      return const <AXNode>[];
    }

    try {
      final raw =
          await controller.runJavaScriptReturningResult(_domExtractionScript);
      final encoded = _normalizeJsResult(raw);
      final decoded = jsonDecode(encoded);
      if (decoded is! List) {
        return const <AXNode>[];
      }

      final nodes = decoded
          .whereType<Map>()
          .map((node) => AXNode.fromJson(node.cast<String, Object?>()))
          .toList(growable: false);

      return AXTreeFilter.filter(nodes);
    } catch (_) {
      return const <AXNode>[];
    }
  }

  String _normalizeJsResult(Object? raw) {
    if (raw == null) {
      return "[]";
    }

    final text = raw.toString();
    if (text.isEmpty) {
      return "[]";
    }

    try {
      final parsed = jsonDecode(text);
      if (parsed is String) {
        return parsed;
      }
    } catch (_) {
      // Ignore and treat text as already-decoded JSON.
    }

    return text;
  }
}

class WorkbenchBrowserProxy implements BrowserProxy {
  final WorkbenchWebViewBridge _bridge;

  WorkbenchBrowserProxy(this._bridge);

  @override
  Future<String> executeScript(String script) => _bridge.executeScript(script);

  @override
  Future<void> load(String url) => _bridge.load(url);
}

class WorkbenchAXTreeExtractor implements AXTreeExtractor {
  final WorkbenchWebViewBridge _bridge;

  WorkbenchAXTreeExtractor(this._bridge);

  @override
  Future<List<AXNode>> extractFiltered() => _bridge.extractFiltered();
}

const String _domExtractionScript = r'''
(() => {
  const entries = [];
  const cssEscape = (value) => {
    if (typeof CSS !== 'undefined' && CSS.escape) {
      return CSS.escape(value);
    }
    return String(value).replace(/[^a-zA-Z0-9_-]/g, '\\$&');
  };

  const selectorFor = (el) => {
    if (!el || !el.tagName) return '';
    if (el.id) return `#${cssEscape(el.id)}`;

    const segments = [];
    let current = el;
    let depth = 0;
    while (current && current.nodeType === 1 && depth < 5) {
      const tag = current.tagName.toLowerCase();
      if (tag === 'html' || tag === 'body') {
        segments.unshift(tag);
        break;
      }

      let segment = tag;
      if (current.classList && current.classList.length > 0) {
        const cls = Array.from(current.classList)
          .filter((c) => c && !c.includes(':'))
          .slice(0, 2)
          .map((c) => `.${cssEscape(c)}`)
          .join('');
        if (cls) {
          segment += cls;
        }
      }

      const siblings = current.parentElement
        ? Array.from(current.parentElement.children).filter((c) => c.tagName === current.tagName)
        : [];
      if (siblings.length > 1) {
        segment += `:nth-of-type(${siblings.indexOf(current) + 1})`;
      }

      segments.unshift(segment);
      current = current.parentElement;
      depth += 1;
    }

    return segments.join(' > ');
  };

  const push = (el, role, index) => {
    const text = (el.innerText || el.textContent || '').trim();
    const value = (el.value || '').toString();
    const aria = (el.getAttribute('aria-label') || '').trim();
    const placeholder = (el.getAttribute('placeholder') || '').trim();
    const title = (el.getAttribute('title') || '').trim();
    const name = aria || placeholder || title || text;
    const selector = selectorFor(el);
    entries.push({
      nodeId: selector || `${role}-${index}`,
      role,
      name,
      value: value || null,
    });
  };

  const collect = (selector, role) => {
    document.querySelectorAll(selector).forEach((el, index) => push(el, role, index));
  };

  collect('input[type="text"], input:not([type]), textarea, [contenteditable="true"], [role="textbox"]', 'textbox');
  collect('button, input[type="button"], input[type="submit"], [role="button"]', 'button');
  collect('a[href], [role="link"]', 'link');
  collect('p, [role="paragraph"]', 'paragraph');
  collect('li, [role="listitem"]', 'listitem');
  collect('h1, h2, h3, h4, h5, h6, [role="heading"]', 'heading');
  collect('span, div, label', 'statictext');

  return JSON.stringify(entries);
})();
''';
