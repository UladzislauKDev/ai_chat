import 'dart:async';
import 'dart:convert';
import 'package:daily_flutter/daily_flutter.dart';
import 'package:flutter_application_ai/feature/ai_chat/model/session_config.dart';

enum CallServiceEvent { connected, disconnected }

class BotOutputEvent {
  const BotOutputEvent(this.text);

  final String text;
}

class UserTranscriptionEvent {
  const UserTranscriptionEvent(this.text);

  final String text;
}

class CallService {
  CallClient? _client;
  StreamSubscription? _eventSubscription;

  // Outgoing streams consumed by the BLoC
  final _callEvents = StreamController<CallServiceEvent>.broadcast();
  final _botOutput = StreamController<BotOutputEvent>.broadcast();
  final _userTranscription =
      StreamController<UserTranscriptionEvent>.broadcast();

  Stream<CallServiceEvent> get callEvents => _callEvents.stream;
  Stream<BotOutputEvent> get botOutput => _botOutput.stream;
  Stream<UserTranscriptionEvent> get userTranscription =>
      _userTranscription.stream;

  bool get isConnected => _client?.callState == CallState.joined;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    await _disposeClient();
    _client = await CallClient.create();
    _subscribeToEvents();
  }

  // ── Join / Leave ──────────────────────────────────────────────────────────

  Future<void> join(SessionConfig config) async {
    if (_client == null) await init();

    final settings = ClientSettingsUpdate.set(
      inputs: InputSettingsUpdate.set(
        microphone: MicrophoneInputSettingsUpdate.set(
          isEnabled: BoolUpdate.set(true),
        ),
      ),
      publishing: PublishingSettingsUpdate.set(
        microphone: MicrophonePublishingSettingsUpdate.set(
          isPublishing: BoolUpdate.set(true),
        ),
      ),
    );

    await _client!.join(
      url: Uri.parse(config.roomUrl),
      token: config.token,
      clientSettings: settings,
    );

    await _client!.setInputsEnabled(microphone: true);
  }

  Future<void> leave() async {
    await _client?.leave();
  }

  // ── Microphone ────────────────────────────────────────────────────────────

  Future<void> setMicEnabled(bool enabled) async {
    await _client?.setInputsEnabled(microphone: enabled);
  }

  // ── Text message ──────────────────────────────────────────────────────────

  Future<void> sendTextMessage(String text) async {
    if (_client == null) return;

    final payload = jsonEncode({
      'label': 'rtvi-ai',
      'type': 'action',
      'data': {
        'actions': [
          {
            'service': 'llm',
            'action': 'append_to_messages',
            'arguments': [
              {
                'name': 'messages',
                'value': [
                  {'role': 'user', 'content': text},
                ],
              },
            ],
          },
          {'service': 'llm', 'action': 'run', 'arguments': []},
        ],
      },
    });

    await _client!.sendAppMessage(payload, null);
  }

  // ── Event subscription ────────────────────────────────────────────────────

  void _subscribeToEvents() {
    _eventSubscription?.cancel();
    _eventSubscription = _client!.events.listen((event) {
      final state = _client!.callState;

      if (state == CallState.joined) {
        _callEvents.add(CallServiceEvent.connected);
      } else if (state == CallState.left || state == CallState.initialized) {
        _callEvents.add(CallServiceEvent.disconnected);
      }
      print('📡 Daily event: $event');

      if (event is AppMessageReceivedEvent) {
        _handleAppMessage(event);
      }
    });
  }

  void _handleAppMessage(AppMessageReceivedEvent event) {
    try {
      final decoded = jsonDecode(event.data.toString());
      if (decoded is! Map) return;
      if (decoded['label'] != 'rtvi-ai') return;

      final type = decoded['type'];
      final data = decoded['data'];

      // ── Bot output (sentence, already spoken) ─────────────────────────────
      if (type == 'bot-output' && data is Map) {
        final aggregatedBy = data['aggregated_by']?.toString();
        final text = data['text']?.toString().trim();

        if (text == null || text.isEmpty) return;
        if (aggregatedBy != 'sentence') return;

        _botOutput.add(BotOutputEvent(text));
        return;
      }

      // ── User transcription (final only) ───────────────────────────────────
      if (type == 'user-transcription' && data is Map) {
        final isFinal = data['final'] == true;
        final text = data['text']?.toString().trim();

        if (!isFinal || text == null || text.isEmpty) return;

        _userTranscription.add(UserTranscriptionEvent(text));
        return;
      }
    } catch (e) {
      // ignore parse errors
    }
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  Future<void> _disposeClient() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    await _client?.dispose();
    _client = null;
  }

  Future<void> dispose() async {
    await _disposeClient();
    await _callEvents.close();
    await _botOutput.close();
    await _userTranscription.close();
  }
}
