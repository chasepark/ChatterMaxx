import "ax_node.dart";

abstract interface class AXTreeExtractor {
  Future<List<AXNode>> extractFiltered();
}
