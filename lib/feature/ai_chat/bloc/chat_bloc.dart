import 'dart:async';

import 'package:flutter_application_ai/feature/ai_chat/bloc/chat_event.dart';
import 'package:flutter_application_ai/feature/ai_chat/bloc/chat_state.dart';
import 'package:flutter_application_ai/feature/ai_chat/model/chat_message.dart';
import 'package:flutter_application_ai/feature/ai_chat/services/call_service.dart';
import 'package:flutter_application_ai/feature/ai_chat/services/session_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required SessionService sessionService,
    required CallService callService,
  }) : _sessionService = sessionService,
       _callService = callService,
       super(const ChatState()) {
    on<ChatConnectRequested>(_onConnectRequested);
    on<ChatDisconnectRequested>(_onDisconnectRequested);
    on<ChatMicToggled>(_onMicToggled);
    on<ChatTextMessageSent>(_onTextMessageSent);

    // Internal
    on<ChatCallConnected>(_onCallConnected);
    on<ChatCallDisconnected>(_onCallDisconnected);
    on<ChatBotOutputReceived>(_onBotOutputReceived);
    on<ChatUserTranscriptionReceived>(_onUserTranscriptionReceived);

    _subscribeToServiceStreams();
  }

  final SessionService _sessionService;
  final CallService _callService;

  StreamSubscription? _callEventsSub;
  StreamSubscription? _botOutputSub;
  StreamSubscription? _userTranscriptionSub;

  // ── Service stream subscriptions ──────────────────────────────────────────

  void _subscribeToServiceStreams() {
    _callEventsSub = _callService.callEvents.listen((e) {
      if (e == CallServiceEvent.connected) add(ChatCallConnected());
      if (e == CallServiceEvent.disconnected) add(ChatCallDisconnected());
    });

    _botOutputSub = _callService.botOutput.listen((e) {
      add(ChatBotOutputReceived(e.text));
    });

    _userTranscriptionSub = _callService.userTranscription.listen((e) {
      add(ChatUserTranscriptionReceived(e.text));
    });
  }

  // ── Handlers ──────────────────────────────────────────────────────────────

  Future<void> _onConnectRequested(
    ChatConnectRequested event,
    Emitter<ChatState> emit,
  ) async {
    if (state.isConnecting || state.isConnected) return;

    emit(
      state.copyWith(
        connectionStatus: ConnectionStatus.connecting,
        clearError: true,
      ),
    );

    try {
      await Permission.microphone.request();

      final config = await _sessionService.createSession();
      await _callService.init();
      await _callService.join(config);
    } catch (e) {
      print('Connection error: $e');
      emit(
        state.copyWith(
          connectionStatus: ConnectionStatus.disconnected,
          error: e.toString(),
        ),
      );
    }
  }

  Future<void> _onDisconnectRequested(
    ChatDisconnectRequested event,
    Emitter<ChatState> emit,
  ) async {
    await _callService.leave();
    emit(
      state.copyWith(
        connectionStatus: ConnectionStatus.disconnected,
        micEnabled: false,
        clearBotIndex: true,
      ),
    );
  }

  Future<void> _onMicToggled(
    ChatMicToggled event,
    Emitter<ChatState> emit,
  ) async {
    final newEnabled = !state.micEnabled;

    await _callService.setMicEnabled(enabled: newEnabled);

    emit(state.copyWith(micEnabled: newEnabled));
  }

  Future<void> _onTextMessageSent(
    ChatTextMessageSent event,
    Emitter<ChatState> emit,
  ) async {
    if (!state.isConnected) return;
    final text = event.text.trim();
    if (text.isEmpty) return;

    // Show user message immediately
    final messages = List<ChatMessage>.from(state.messages)..add(ChatMessage(text: text, role: MessageRole.user));

    // Close current bot bubble so next bot reply starts fresh
    emit(state.copyWith(messages: messages, clearBotIndex: true));

    await _callService.sendTextMessage(text);
  }

  // ── Internal call events ──────────────────────────────────────────────────

  void _onCallConnected(ChatCallConnected event, Emitter<ChatState> emit) {
    emit(
      state.copyWith(
        connectionStatus: ConnectionStatus.connected,
        micEnabled: state.micEnabled,
      ),
    );
  }

  void _onCallDisconnected(
    ChatCallDisconnected event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        connectionStatus: ConnectionStatus.disconnected,
        micEnabled: false,
        clearBotIndex: true,
      ),
    );
  }

  /// Appends bot text to the current bubble, or creates a new one.
  void _onBotOutputReceived(
    ChatBotOutputReceived event,
    Emitter<ChatState> emit,
  ) {
    final messages = List<ChatMessage>.from(state.messages);
    final idx = state.currentBotMessageIndex;

    if (idx == null) {
      // New bot bubble
      messages.add(ChatMessage(text: event.text, role: MessageRole.bot));
      emit(
        state.copyWith(
          messages: messages,
          currentBotMessageIndex: messages.length - 1,
        ),
      );
    } else {
      // Append to existing bubble
      final old = messages[idx];
      messages[idx] = old.copyWith(text: '${old.text} ${event.text}');
      emit(state.copyWith(messages: messages));
    }
  }

  /// Adds user transcription and closes the current bot bubble.
  void _onUserTranscriptionReceived(
    ChatUserTranscriptionReceived event,
    Emitter<ChatState> emit,
  ) {
    final messages = List<ChatMessage>.from(state.messages);

    if (messages.isNotEmpty && messages.last.isUser) {
      final old = messages.last;
      messages[messages.length - 1] = old.copyWith(
        text: '${old.text} ${event.text}',
      );
    } else {
      messages.add(ChatMessage(text: event.text, role: MessageRole.user));
    }

    // Close bot bubble — next bot reply starts a new one
    emit(state.copyWith(messages: messages, clearBotIndex: true));
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  @override
  Future<void> close() async {
    await _callEventsSub?.cancel();
    await _botOutputSub?.cancel();
    await _userTranscriptionSub?.cancel();
    await _callService.dispose();
    return super.close();
  }
}
