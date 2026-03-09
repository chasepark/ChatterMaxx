sealed class MacroCommand {
  const MacroCommand();
}

class ClickMacro extends MacroCommand {
  final String selector;
  const ClickMacro(this.selector);
}

class TypeMacro extends MacroCommand {
  final String text;
  const TypeMacro(this.text);
}

class NavigateMacro extends MacroCommand {
  final String url;
  const NavigateMacro(this.url);
}

class WaitMacro extends MacroCommand {
  final int milliseconds;
  const WaitMacro(this.milliseconds);
}

class ObserveMacro extends MacroCommand {
  const ObserveMacro();
}
