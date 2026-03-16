import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openclaw_client/openclaw_client.dart';
import 'package:test/test.dart';

OpenClawClient _client(MockClient mock) => OpenClawClient(
      baseUrl: 'http://localhost/v1',
      token: 'test-token',
      httpClient: mock,
    );

void main() {
  group('listAgents', () {
    test('parses agent list from /models response', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/models'));
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode({
            'object': 'list',
            'data': [
              {'id': 'agent-1', 'display_name': 'Agent One'},
              {'id': 'agent-2', 'display_name': 'Agent Two'},
            ],
          }),
          200,
        );
      });

      final client = _client(mock);
      final agents = await client.listAgents();

      expect(agents, hasLength(2));
      expect(agents[0].id, 'agent-1');
      expect(agents[0].displayName, 'Agent One');
      expect(agents[1].id, 'agent-2');
      client.dispose();
    });

    test('throws OpenClawException on non-200 response', () async {
      final mock = MockClient(
        (_) async => http.Response('Unauthorized', 401),
      );
      final client = _client(mock);
      await expectLater(client.listAgents(), throwsA(isA<OpenClawException>()));
      client.dispose();
    });
  });

  group('chat', () {
    test('returns assistant content from response', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/chat/completions'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['model'], 'agent-1');
        expect(body['stream'], isNull);

        return http.Response(
          jsonEncode({
            'id': 'chatcmpl-123',
            'model': 'agent-1',
            'choices': [
              {
                'message': {'role': 'assistant', 'content': 'Hello there!'},
                'finish_reason': 'stop',
              }
            ],
          }),
          200,
        );
      });

      final client = _client(mock);
      final reply = await client.chat(
        agentId: 'agent-1',
        messages: [ChatMessage.user('Hi')],
      );

      expect(reply, 'Hello there!');
      client.dispose();
    });

    test('sends x-openclaw-session-key when provided', () async {
      final mock = MockClient((request) async {
        expect(request.headers['x-openclaw-session-key'], 'my-session');
        return http.Response(
          jsonEncode({
            'id': 'x',
            'model': 'a',
            'choices': [
              {
                'message': {'role': 'assistant', 'content': 'ok'},
                'finish_reason': 'stop',
              }
            ],
          }),
          200,
        );
      });

      final client = _client(mock);
      final reply = await client.chat(
        agentId: 'agent-1',
        messages: [ChatMessage.user('Hi')],
        sessionKey: 'my-session',
      );
      expect(reply, 'ok');
      client.dispose();
    });

    test('sends default session key from constructor', () async {
      final mock = MockClient((request) async {
        expect(request.headers['x-openclaw-session-key'], 'default-key');
        return http.Response(
          jsonEncode({
            'id': 'x',
            'model': 'a',
            'choices': [
              {
                'message': {'role': 'assistant', 'content': 'ok'},
                'finish_reason': 'stop',
              }
            ],
          }),
          200,
        );
      });

      final client = OpenClawClient(
        baseUrl: 'http://localhost/v1',
        token: 'test-token',
        defaultSessionKey: 'default-key',
        httpClient: mock,
      );
      final reply = await client.chat(
        agentId: 'agent-1',
        messages: [ChatMessage.user('Hi')],
      );
      expect(reply, 'ok');
      client.dispose();
    });

    test('throws OpenClawException on non-200 response', () async {
      final mock = MockClient(
        (_) async => http.Response('Internal Server Error', 500),
      );
      final client = _client(mock);
      await expectLater(
        client.chat(agentId: 'a', messages: [ChatMessage.user('hi')]),
        throwsA(isA<OpenClawException>()),
      );
      client.dispose();
    });
  });

  group('streamChat', () {
    test('yields text deltas from SSE stream', () async {
      final sseBody = [
        'data: ${jsonEncode({
          'choices': [
            {'delta': {'content': 'Hello'}, 'finish_reason': null}
          ]
        })}',
        'data: ${jsonEncode({
          'choices': [
            {'delta': {'content': ' world'}, 'finish_reason': null}
          ]
        })}',
        'data: [DONE]',
      ].join('\n');

      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/chat/completions'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['stream'], true);
        return http.Response(sseBody, 200);
      });

      final client = _client(mock);
      final deltas = await client
          .streamChat(
            agentId: 'agent-1',
            messages: [ChatMessage.user('Hi')],
          )
          .toList();

      expect(deltas, ['Hello', ' world']);
      client.dispose();
    });

    test('throws OpenClawException on non-200 stream response', () async {
      final mock = MockClient(
        (_) async => http.Response('Bad Request', 400),
      );

      final client = _client(mock);
      await expectLater(
        client
            .streamChat(agentId: 'a', messages: [ChatMessage.user('hi')])
            .toList(),
        throwsA(isA<OpenClawException>()),
      );
      client.dispose();
    });
  });

  group('ChatMessage', () {
    test('convenience constructors set correct roles', () {
      expect(ChatMessage.user('x').role, 'user');
      expect(ChatMessage.assistant('x').role, 'assistant');
      expect(ChatMessage.system('x').role, 'system');
    });

    test('toJson serialises correctly', () {
      final msg = ChatMessage.user('hello');
      expect(msg.toJson(), {'role': 'user', 'content': 'hello'});
    });
  });

  group('OpenClawAgent', () {
    test('falls back to id when display_name missing', () {
      final agent = OpenClawAgent.fromJson({'id': 'my-agent'});
      expect(agent.displayName, 'my-agent');
    });

    test('uses display_name when present', () {
      final agent =
          OpenClawAgent.fromJson({'id': 'my-agent', 'display_name': 'My Agent'});
      expect(agent.displayName, 'My Agent');
    });
  });
}
