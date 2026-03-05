import 'dart:convert';
import 'package:flutter_application_ai/feature/ai_chat/model/session_config.dart';
import 'package:http/http.dart' as http;

class SessionService {
  final String serverUrl;

  const SessionService({required this.serverUrl});

  /// Requests a new session from the server.
  /// Returns [SessionConfig] with roomUrl and token.
  Future<SessionConfig> createSession() async {
    final response = await http.post(
      Uri.parse(serverUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({}),
    );

    if (response.statusCode != 200) {
      throw Exception('Server error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return SessionConfig.fromJson(data);
  }
}
