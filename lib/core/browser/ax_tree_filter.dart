import "ax_node.dart";

class AXTreeFilter {
  static const Set<String> _allowedRoles = <String>{
    "button",
    "textbox",
    "link",
    "paragraph",
    "listitem",
    "heading",
    "statictext",
  };

  static List<AXNode> filter(List<AXNode> input) {
    return input.where((node) {
      if (!_allowedRoles.contains(node.role.toLowerCase())) {
        return false;
      }
      if (node.name.trim().isNotEmpty) {
        return true;
      }
      return (node.value ?? "").trim().isNotEmpty;
    }).toList(growable: false);
  }
}
