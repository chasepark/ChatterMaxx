import "macro_command.dart";

class MacroParser {
  static final RegExp _commandRegex = RegExp(
    r'(?<cmd>CLICK|TYPE|NAVIGATE|WAIT|OBSERVE)\((?:"(?<arg>(?:[^"\\]|\\.)*)")?(?<numarg>\d+)?\)',
  );

  static List<MacroCommand> parse(String llmOutput) {
    final output = <MacroCommand>[];
    for (final m in _commandRegex.allMatches(llmOutput)) {
      final cmd = m.namedGroup("cmd") ?? "";
      final arg = m.namedGroup("arg") ?? "";
      final numArg = m.namedGroup("numarg") ?? "";

      if (cmd == "CLICK") {
        output.add(ClickMacro(arg));
      } else if (cmd == "TYPE") {
        output.add(TypeMacro(_unescapeStringLiteral(arg)));
      } else if (cmd == "NAVIGATE") {
        output.add(NavigateMacro(arg));
      } else if (cmd == "WAIT") {
        final ms = int.tryParse(numArg);
        if (ms != null) {
          output.add(WaitMacro(ms));
        }
      } else if (cmd == "OBSERVE") {
        output.add(const ObserveMacro());
      }
    }
    return output;
  }

  static String _unescapeStringLiteral(String s) {
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == "\\" && i + 1 < s.length) {
        final next = s[i + 1];
        if (next == "\"") {
          out.write("\"");
          i++;
        } else if (next == "\\") {
          out.write("\\");
          i++;
        } else if (next == "n") {
          out.write("\n");
          i++;
        } else if (next == "r") {
          out.write("\r");
          i++;
        } else if (next == "t") {
          out.write("\t");
          i++;
        } else {
          out.write("\\");
          out.write(next);
          i++;
        }
      } else {
        out.write(c);
      }
    }
    return out.toString();
  }
}
