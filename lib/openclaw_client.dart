/// Dart client library for OpenClaw — the personal AI agent platform.
///
/// Provides chat completions (streaming and non-streaming), agent discovery,
/// session key support, and self-signed certificate handling.
library openclaw_client;

export 'src/client.dart' show OpenClawClient, OpenClawException;
export 'src/models/agent.dart' show OpenClawAgent;
export 'src/models/chat_message.dart' show ChatMessage;
export 'src/models/chat_response.dart' show ChatResponse;
export 'src/models/instance.dart' show OpenClawInstance;
