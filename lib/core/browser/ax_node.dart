class AXNode {
  final String nodeId;
  final String role;
  final String name;
  final String? value;

  const AXNode({
    required this.nodeId,
    required this.role,
    required this.name,
    this.value,
  });

  factory AXNode.fromJson(Map<String, Object?> json) {
    return AXNode(
      nodeId: (json["nodeId"] ?? "").toString(),
      role: (json["role"] ?? "").toString(),
      name: (json["name"] ?? "").toString(),
      value: json["value"]?.toString(),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        "nodeId": nodeId,
        "role": role,
        "name": name,
        "value": value,
      };
}
