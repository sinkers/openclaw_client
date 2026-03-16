# openclaw_client

A Dart client library for [OpenClaw](https://openclaw.ai) — the personal AI agent platform that lets you run and manage AI agents on your own infrastructure.

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  openclaw_client: ^0.1.0
```

Then run `dart pub get`.

## Quick start

```dart
import 'package:openclaw_client/openclaw_client.dart';

final client = OpenClawClient(
  baseUrl: 'http://10.3.0.41:18789/v1',
  token: 'your-token',
);

// Discover available agents
final agents = await client.listAgents();
print(agents.map((a) => a.displayName).join(', '));

// Single-turn chat
final reply = await client.chat(
  agentId: agents.first.id,
  messages: [ChatMessage.user('Hello!')],
);
print(reply);

// Streaming chat
await for (final delta in client.streamChat(
  agentId: agents.first.id,
  messages: [ChatMessage.user('Tell me a joke.')],
)) {
  stdout.write(delta);
}

client.dispose();
```

## Configuration

| Parameter | Type | Default | Description |
|---|---|---|---|
| `baseUrl` | `String` | required | Base URL of the OpenClaw instance, e.g. `http://10.3.0.41:18789/v1` |
| `token` | `String` | required | Bearer token for authentication |
| `defaultSessionKey` | `String?` | `null` | Default value for the `x-openclaw-session-key` header |
| `allowBadCertificate` | `bool` | `false` | Accept self-signed / invalid TLS certificates |

### Per-request session key

Pass `sessionKey` to `chat()` or `streamChat()` to override the default for a single request:

```dart
final reply = await client.chat(
  agentId: 'my-agent',
  messages: [ChatMessage.user('Hi')],
  sessionKey: 'session-abc123',
);
```

## Getting a token

Visit [openclaw.ai](https://openclaw.ai) to create an account and obtain an API token for your OpenClaw instance.

## API reference

### `OpenClawClient`

| Method | Returns | Description |
|---|---|---|
| `listAgents()` | `Future<List<OpenClawAgent>>` | Lists all agents registered on the instance |
| `chat(agentId, messages, [sessionKey])` | `Future<String>` | Single-turn chat completion |
| `streamChat(agentId, messages, [sessionKey])` | `Stream<String>` | Streaming chat, yields text deltas |
| `dispose()` | `void` | Closes the underlying HTTP client |

### Models

- **`ChatMessage`** — `role` + `content`; convenience constructors: `ChatMessage.user(...)`, `ChatMessage.assistant(...)`, `ChatMessage.system(...)`
- **`OpenClawAgent`** — `id`, `displayName`
- **`ChatResponse`** — `id`, `model`, `content`, `finishReason`
- **`OpenClawInstance`** — value object for grouping connection config

## License

MIT
