/// Configuration for an OpenClaw instance.
class OpenClawInstance {
  final String name;
  final String baseUrl;
  final String token;
  final bool allowBadCertificate;

  const OpenClawInstance({
    required this.name,
    required this.baseUrl,
    required this.token,
    this.allowBadCertificate = false,
  });
}
