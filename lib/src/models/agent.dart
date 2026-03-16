/// Represents an OpenClaw agent returned by the /v1/models endpoint.
class OpenClawAgent {
  final String id;
  final String displayName;

  const OpenClawAgent({required this.id, required this.displayName});

  factory OpenClawAgent.fromJson(Map<String, dynamic> json) {
    return OpenClawAgent(
      id: json['id'] as String,
      displayName: (json['display_name'] ?? json['id']) as String,
    );
  }

  @override
  String toString() => 'OpenClawAgent(id: $id, displayName: $displayName)';
}
