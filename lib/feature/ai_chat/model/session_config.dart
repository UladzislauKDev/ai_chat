class SessionConfig {
  const SessionConfig({
    required this.roomUrl,
    required this.token,
  });

  final String roomUrl;
  final String token;

  factory SessionConfig.fromJson(Map<String, dynamic> json) => SessionConfig(
    roomUrl: json['url'] as String,
    token: json['token'] as String,
  );
}
