import 'dart:io';

import 'package:openclaw_client/openclaw_client.dart';

Future<void> main() async {
  final client = OpenClawClient(
    baseUrl: 'http://10.3.0.41:18789/v1',
    token: 'your-token-here',
    defaultSessionKey: 'optional-session-key',
    allowBadCertificate: false,
  );

  try {
    // Discover available agents
    final agents = await client.listAgents();
    print('Available agents:');
    for (final agent in agents) {
      print('  ${agent.id} — ${agent.displayName}');
    }

    if (agents.isEmpty) {
      print('No agents available.');
      return;
    }

    final agentId = agents.first.id;

    // Single-turn chat completion
    final reply = await client.chat(
      agentId: agentId,
      messages: [ChatMessage.user('Hello! What can you help me with?')],
    );
    print('\nAgent reply: $reply');

    // Streaming chat completion
    print('\nStreaming response:');
    await for (final delta in client.streamChat(
      agentId: agentId,
      messages: [ChatMessage.user('Tell me a short joke.')],
    )) {
      stdout.write(delta);
    }
    print('');
  } finally {
    client.dispose();
  }
}
