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
  // connected / disconnected
  final _callEvents = StreamController<CallServiceEvent>.broadcast();
  //слова от бота (только уже произнесённые, spoken == true)
  final _botOutput = StreamController<BotOutputEvent>.broadcast();
  //финальная транскрипция речи пользователя
  final _userTranscription = StreamController<UserTranscriptionEvent>.broadcast();

  Stream<CallServiceEvent> get callEvents => _callEvents.stream;
  Stream<BotOutputEvent> get botOutput => _botOutput.stream;
  Stream<UserTranscriptionEvent> get userTranscription => _userTranscription.stream;

  bool get isConnected => _client?.callState == CallState.joined;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    try {
      await _disposeClient();

      _client = await CallClient.create();

      _subscribeToEvents();
    } catch (e) {
      print('Initialization error: $e');

      rethrow;
    }
  }

  // ── Join / Leave ──────────────────────────────────────────────────────────

  Future<void> join(SessionConfig config) async {
    try {
      if (_client == null) await init();

      if (_client case final client?) {
        const settings = ClientSettingsUpdate.set(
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

        await client.join(
          url: Uri.parse(config.roomUrl),
          token: config.token,
          clientSettings: settings,
        );

        await client.setInputsEnabled(microphone: true);
      }
    } catch (e) {
      print('Join error: $e');
      rethrow;
    }
  }

  Future<void> leave() async {
    try {
      await _client?.leave();
    } catch (e) {
      print('Leave error: $e');
    }
  }

  // ── Microphone ────────────────────────────────────────────────────────────

  Future<void> setMicEnabled({required bool enabled}) async {
    try {
      await _client?.setInputsEnabled(microphone: enabled);
    } catch (e) {
      print('Mic toggle error: $e');
    }
  }

  // ── Text message ──────────────────────────────────────────────────────────

  Future<void> sendTextMessage(String text) async {
    try {
      if (_client case final client?) {
        final payload = jsonEncode({
          'label': 'rtvi-ai',
          'type': 'send-text',
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'data': {
            'content': text,
            'options': {
              'run_immediately': true,
              'audio_response': true,
            },
          },
        });

        await client.sendAppMessage(payload, null);
      }
    } catch (e) {
      print('Send message error: $e');
    }
  }

  // ── Event subscription ────────────────────────────────────────────────────

  void _subscribeToEvents() {
    if (_client case final client?) {
      _eventSubscription?.cancel();
      _eventSubscription = client.events.listen((event) {
        final state = client.callState;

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
        final spoken = data["spoken"];

        if (text == null || text.isEmpty) return;

        if (aggregatedBy == "word" && spoken == true) {
          _botOutput.add(BotOutputEvent(text));
        }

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
      print('Message handling error: $e');
    }
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  Future<void> _disposeClient() async {
    try {
      await _eventSubscription?.cancel();
      _eventSubscription = null;
      await _client?.dispose();
      _client = null;
    } catch (e) {
      print('Leave error during dispose: $e');
    }
  }

  Future<void> dispose() async {
    try {
      await _disposeClient();
      await _callEvents.close();
      await _botOutput.close();
      await _userTranscription.close();
    } catch (e) {
      print('Error during dispose: $e');
    }
  }
}
