import 'dart:convert';
import 'package:flutter_application_ai/feature/ai_chat/model/session_config.dart';
import 'package:http/http.dart' as http;

class SessionService {
  const SessionService({required this.serverUrl});

  final String serverUrl;

  /// Requests a new session from the server.
  /// Returns [SessionConfig] with roomUrl and token.
  Future<SessionConfig> createSession() async {
    final credentials = base64Encode(utf8.encode('admin:StarPipe2026@2'));

    final response = await http.post(
      Uri.parse(serverUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Basic $credentials',
      },
      body: jsonEncode({}),
    );
    if (response.statusCode != 200) {
      throw Exception('Server error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return SessionConfig.fromJson(data);
  }
}
