import "../browser/browser_proxy.dart";
import "macro_command.dart";

abstract interface class MacroEngine {
  Future<void> execute(MacroCommand command);
}

class BrowserMacroEngine implements MacroEngine {
  final BrowserProxy _browser;

  BrowserMacroEngine(this._browser);

  @override
  Future<void> execute(MacroCommand command) async {
    if (command is ClickMacro) {
      final selector = _escapeJs(command.selector);
      await _browser.executeScript("""
(() => {
  const isVisible = (target) => {
    if (!target) return false;
    const style = window.getComputedStyle(target);
    if (style.display === "none" || style.visibility === "hidden") return false;
    const rect = target.getBoundingClientRect();
    return rect.width > 0 && rect.height > 0;
  };

  const findSubmitFallback = () => {
    const candidates = Array.from(
      document.querySelectorAll(
        'button, input[type="submit"], input[type="button"], [role="button"], [aria-label]'
      )
    );
    const score = (el) => {
      const text = (
        (el.innerText || el.textContent || "") +
        " " +
        (el.getAttribute("aria-label") || "") +
        " " +
        (el.getAttribute("title") || "") +
        " " +
        (el.getAttribute("name") || "") +
        " " +
        (el.getAttribute("id") || "")
      ).toLowerCase();
      if (!isVisible(el)) return -1;
      if (text.includes("send")) return 100;
      if (text.includes("submit")) return 95;
      if (text.includes("enter")) return 90;
      if (text.includes("go")) return 85;
      if (text.includes("ask")) return 80;
      return 0;
    };

    return candidates
      .map((el) => ({ el, score: score(el) }))
      .filter((item) => item.score > 0)
      .sort((a, b) => b.score - a.score)[0]?.el ?? null;
  };

  const s = "$selector";
  let el = null;
  try {
    el = document.querySelector(s);
  } catch (_) {
    // Ignore invalid selector and continue with fallback lookup.
  }

  if (!el && s) {
    el = document.getElementById(s) || document.querySelector(`[name="\${s.replace(/"/g, '\\"')}"]`);
  }

  if (!el) {
    el = findSubmitFallback();
  }

  if (el) {
    if (typeof el.focus === "function") {
      el.focus();
    }
    if (typeof el.click === "function") {
      el.click();
    } else {
      el.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
    }
    return "ok";
  }

  const active = document.activeElement;
  if (active) {
    active.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", code: "Enter", bubbles: true }));
    active.dispatchEvent(new KeyboardEvent("keypress", { key: "Enter", code: "Enter", bubbles: true }));
    active.dispatchEvent(new KeyboardEvent("keyup", { key: "Enter", code: "Enter", bubbles: true }));
    const form = active.form || active.closest?.("form");
    if (form && typeof form.requestSubmit === "function") {
      form.requestSubmit();
    } else if (form && typeof form.submit === "function") {
      form.submit();
    }
    return "ok-enter";
  }

  return "";
})();
""");
      return;
    }

    if (command is TypeMacro) {
      final escaped = _escapeJs(command.text);
      await _browser.executeScript("""
(() => {
  const isEditable = (target) => {
    if (!target) return false;
    if (target.isContentEditable) return true;
    if (target.tagName === "TEXTAREA") return true;
    if (target.tagName === "INPUT") {
      const t = (target.type || "text").toLowerCase();
      return ["text", "search", "url", "email", "tel", "password", ""].includes(t);
    }
    return false;
  };

  let el = document.activeElement;
  if (!isEditable(el)) {
    el = document.querySelector('textarea, input[type="text"], input:not([type]), input[type="search"], [contenteditable="true"], [role="textbox"]');
  }
  if (!el) return "";

  if (typeof el.focus === "function") {
    el.focus();
  }

  if (el.isContentEditable) {
    el.textContent = "$escaped";
  } else {
    try {
      const proto = el.tagName === "TEXTAREA"
        ? window.HTMLTextAreaElement.prototype
        : window.HTMLInputElement.prototype;
      const descriptor = Object.getOwnPropertyDescriptor(proto, "value");
      if (descriptor && descriptor.set) {
        descriptor.set.call(el, "$escaped");
      } else {
        el.value = "$escaped";
      }
    } catch (_) {
      el.value = "$escaped";
    }
  }

  el.dispatchEvent(new Event("input", { bubbles: true }));
  el.dispatchEvent(new Event("change", { bubbles: true }));
  return "ok";
})();
""");
      return;
    }

    if (command is NavigateMacro) {
      await _browser.load(command.url);
      return;
    }

    if (command is WaitMacro) {
      await Future<void>.delayed(Duration(milliseconds: command.milliseconds));
      return;
    }
  }

  String _escapeJs(String s) {
    return s
        .replaceAll("\\", "\\\\")
        .replaceAll('"', '\\"')
        .replaceAll("\n", r"\n")
        .replaceAll("\r", r"\r")
        .replaceAll("\u2028", r"\u2028")
        .replaceAll("\u2029", r"\u2029")
        .replaceAll("\u0000", r"\0");
  }
}
