import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/chat_bloc.dart';
import '../../bloc/chat_event.dart';
import '../../bloc/chat_state.dart';

class BottomBar extends StatefulWidget {
  const BottomBar({super.key});

  @override
  State<BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<BottomBar> {
  final _textController = TextEditingController();
  bool _showTextInput = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _sendText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    context.read<ChatBloc>().add(ChatTextMessageSent(text));
    _textController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        if (state.isConnecting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    state.error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              ...[
                if (_showTextInput && state.isConnected)
                  _buildTextRow(context)
                else if (state.isConnected)
                  _buildVoiceRow(context, state),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildVoiceRow(BuildContext context, ChatState state) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: () => context.read<ChatBloc>().add(ChatMicToggled()),
          icon: Icon(
            !state.micEnabled ? Icons.mic_off : Icons.mic,
            color: state.micEnabled ? Colors.green : Colors.grey,
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () => setState(() => _showTextInput = true),
          child: const Text('Type'),
        ),
        const SizedBox(width: 12),
      ],
    );
  }

  Widget _buildTextRow(BuildContext context) {
    return Row(
      children: [
        ElevatedButton(
          onPressed: () => setState(() => _showTextInput = false),
          child: const Text('Voice'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _textController,
            decoration: const InputDecoration(
              hintText: 'Type a message…',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (_) => _sendText(),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(onPressed: _sendText, child: const Text('Send')),
      ],
    );
  }
}
