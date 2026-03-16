import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'models/agent.dart';
import 'models/chat_message.dart';
import 'models/chat_response.dart';

/// Client for the OpenClaw personal AI agent platform.
///
/// Provides chat completions (streaming and non-streaming) and agent
/// discovery via OpenClaw's OpenAI-compatible API.
class OpenClawClient {
  final String _baseUrl;
  final String _token;
  final String? _defaultSessionKey;
  final bool _allowBadCertificate;

  late final http.Client _http;

  OpenClawClient({
    required String baseUrl,
    required String token,
    String? defaultSessionKey,
    bool allowBadCertificate = false,
    http.Client? httpClient,
  })  : _baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl,
        _token = token,
        _defaultSessionKey = defaultSessionKey,
        _allowBadCertificate = allowBadCertificate {
    _http = httpClient ?? _buildClient();
  }

  http.Client _buildClient() {
    if (_allowBadCertificate) {
      final ioClient = HttpClient()
        ..badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
      return IOClient(ioClient);
    }
    return http.Client();
  }

  Map<String, String> _headers({String? sessionKey}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_token',
    };
    final key = sessionKey ?? _defaultSessionKey;
    if (key != null) {
      headers['x-openclaw-session-key'] = key;
    }
    return headers;
  }

  /// Discovers available agents from the /v1/models endpoint.
  Future<List<OpenClawAgent>> listAgents() async {
    final uri = Uri.parse('$_baseUrl/models');
    final response = await _http.get(uri, headers: _headers());

    if (response.statusCode != 200) {
      throw OpenClawException(
        'listAgents failed: ${response.statusCode} ${response.body}',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as List<dynamic>;
    return data
        .cast<Map<String, dynamic>>()
        .map(OpenClawAgent.fromJson)
        .toList();
  }

  /// Sends a chat completion request and returns the assistant's reply.
  Future<String> chat({
    required String agentId,
    required List<ChatMessage> messages,
    String? sessionKey,
  }) async {
    final uri = Uri.parse('$_baseUrl/chat/completions');
    final body = jsonEncode({
      'model': agentId,
      'messages': messages.map((m) => m.toJson()).toList(),
    });

    final response = await _http.post(
      uri,
      headers: _headers(sessionKey: sessionKey),
      body: body,
    );

    if (response.statusCode != 200) {
      throw OpenClawException(
        'chat failed: ${response.statusCode} ${response.body}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return ChatResponse.fromJson(json).content;
  }

  /// Streams a chat completion, yielding text deltas as they arrive.
  Stream<String> streamChat({
    required String agentId,
    required List<ChatMessage> messages,
    String? sessionKey,
  }) async* {
    final uri = Uri.parse('$_baseUrl/chat/completions');
    final requestBody = jsonEncode({
      'model': agentId,
      'messages': messages.map((m) => m.toJson()).toList(),
      'stream': true,
    });

    final request = http.Request('POST', uri);
    request.headers.addAll(_headers(sessionKey: sessionKey));
    request.body = requestBody;

    final streamedResponse = await _http.send(request);

    if (streamedResponse.statusCode != 200) {
      final body = await streamedResponse.stream.bytesToString();
      throw OpenClawException(
        'streamChat failed: ${streamedResponse.statusCode} $body',
      );
    }

    await for (final chunk
        in streamedResponse.stream.transform(utf8.decoder)) {
      for (final line in chunk.split('\n')) {
        final trimmed = line.trim();
        if (!trimmed.startsWith('data: ')) continue;
        final data = trimmed.substring(6);
        if (data == '[DONE]') return;

        try {
          final json = jsonDecode(data) as Map<String, dynamic>;
          final choices = json['choices'] as List<dynamic>;
          if (choices.isEmpty) continue;
          final delta =
              (choices.first as Map<String, dynamic>)['delta']
                  as Map<String, dynamic>?;
          final content = delta?['content'] as String?;
          if (content != null && content.isNotEmpty) {
            yield content;
          }
        } catch (_) {
          // Skip malformed SSE lines
        }
      }
    }
  }

  /// Releases the underlying HTTP client resources.
  void dispose() => _http.close();
}

/// Thrown when an OpenClaw API call fails.
class OpenClawException implements Exception {
  final String message;
  const OpenClawException(this.message);

  @override
  String toString() => 'OpenClawException: $message';
}
