// // import 'package:flutter/material.dart';
// // import 'package:flutter_application_ai/feature/ai_chat_page/widget/ai_chat_page.dart';
// // import 'package:flutter_application_ai/feature/ai_chat_page/widget/chat_scope.dart';

// // void main() => runApp(const App());

// // class App extends StatelessWidget {
// //   const App({super.key});

// //   @override
// //   Widget build(BuildContext context) {
// //     return const MaterialApp(
// //       debugShowCheckedModeBanner: false,
// //       home: ChatScope(child: ChatPage()),
// //     );
// //   }
// // }

// import 'dart:async';

// import 'package:flutter/material.dart';
// import 'package:flutter_application_ai/feature/ai_chat_page/model/chat_message.dart';
// import 'package:flutter_webrtc/flutter_webrtc.dart';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:daily_flutter/daily_flutter.dart';
// import 'package:permission_handler/permission_handler.dart';

// void main() {
//   runApp(const MyApp());
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   // This widget is the root of your application.
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Flutter Demo',
//       theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
//       home: const MyHomePage(title: 'Flutter Demo Home Page'),
//     );
//   }
// }

// class MyHomePage extends StatefulWidget {
//   const MyHomePage({super.key, required this.title});

//   final String title;

//   @override
//   State<MyHomePage> createState() => _MyHomePageState();
// }

// class _MyHomePageState extends State<MyHomePage> {
//   CallClient? _client;
//   StreamSubscription? _eventSubscription;

//   List<ChatMessage> _messages = [];
//   int? _currentBotMessageIndex;

//   bool _clientReady = false;
//   bool _connecting = false;
//   bool _connected = false;
//   bool _micEnabled = false;

//   String _status = "Disconnected";

//   final String serverUrl = "http://192.168.100.237:8000/api/connect";

//   final ScrollController _scrollController = ScrollController();
//   final TextEditingController _textController = TextEditingController();
//   final FocusNode _textFocus = FocusNode();
//   bool _showTextInput = false;

//   @override
//   void initState() {
//     super.initState();
//     _createFreshClient();
//   }

//   // ── Logic (UNCHANGED) ────────────────────────────────────────────────────

//   void _addOrUpdateBotMessage(String textChunk) {
//     setState(() {
//       if (_currentBotMessageIndex == null) {
//         _messages.add(ChatMessage(text: textChunk, isUser: false));
//         _currentBotMessageIndex = _messages.length - 1;
//       } else {
//         final old = _messages[_currentBotMessageIndex!];
//         _messages[_currentBotMessageIndex!] = ChatMessage(
//           text: old.text + textChunk,
//           isUser: false,
//         );
//       }
//     });
//     _scrollToBottom();
//   }

//   void _finishBotMessage() {
//     _currentBotMessageIndex = null;
//   }

//   void _scrollToBottom() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (_scrollController.hasClients) {
//         _scrollController.animateTo(
//           _scrollController.position.maxScrollExtent,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut,
//         );
//       }
//     });
//   }

//   Future<void> _requestPermissions() async {
//     try {
//       await Permission.microphone.request();
//     } catch (e) {
//       print("Permission error: $e");
//     }
//   }

//   Future<void> _createFreshClient() async {
//     try {
//       _client = await CallClient.create();

//       _eventSubscription?.cancel();
//       _eventSubscription = _client!.events.listen(
//         (event) {
//           final state = _client!.callState;

//           print('📡 Daily event: $event');
//           if (event is AppMessageReceivedEvent) {
//             try {
//               final raw = event.data.toString();
//               final decoded = jsonDecode(raw);

//               if (decoded is! Map) return;
//               if (decoded["label"] != "rtvi-ai") return;

//               final type = decoded["type"];
//               final data = decoded["data"];

//               if (type == "bot-output" && data is Map) {
//                 final aggregatedBy = data["aggregated_by"]?.toString();
//                 final spoken = data["spoken"];
//                 final text = data["text"]?.toString()?.trim();

//                 if (text == null || text.isEmpty) return;

//                 // ✅ Показываем только когда spoken == true
//                 if (aggregatedBy == "word" && spoken == true) {
//                   _addOrUpdateBotMessage(' $text');
//                 }
//                 return;
//               }

//               if (type == "user-transcription" && data is Map) {
//                 final bool isFinal = data["final"] == true;
//                 final text = data["text"]?.toString()?.trim();

//                 if (!isFinal || text == null || text.isEmpty) return;

//                 _finishBotMessage();

//                 setState(() {
//                   if (_messages.isNotEmpty && _messages.last.isUser) {
//                     final old = _messages.last;
//                     _messages[_messages.length - 1] = ChatMessage(
//                       text: old.text + " " + text,
//                       isUser: true,
//                     );
//                   } else {
//                     _messages.add(ChatMessage(text: text, isUser: true));
//                   }
//                 });
//                 _scrollToBottom();
//                 return;
//               }
//             } catch (e) {
//               print("JSON parse error: $e");
//             }
//           }

//           if (state == CallState.joined) {
//             setState(() {
//               _connected = true;
//               _connecting = false;
//               _status = "Connected to bot";
//             });
//           }

//           if (state == CallState.left || state == CallState.initialized) {
//             setState(() {
//               _connected = false;
//               _micEnabled = false;
//               _status = "Disconnected";
//             });
//           }
//         },
//         onError: (error) {
//           setState(() {
//             _status = "Stream error: $error";
//           });
//         },
//       );

//       setState(() {
//         _clientReady = true;
//       });
//     } catch (e) {
//       print("1 Error: $e");
//       setState(() {
//         _status = "Client init error: $e";
//       });
//     }
//   }

//   Future<void> _startSession() async {
//     if (_connecting) return;

//     setState(() {
//       _connecting = true;
//       _status = "Requesting session...";
//     });

//     try {
//       final response = await http.post(
//         Uri.parse(serverUrl),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({}),
//       );

//       print('1212');

//       if (response.statusCode != 200) {
//         throw Exception("Server error ${response.statusCode}");
//       }

//       final data = jsonDecode(response.body);
//       final String roomUrl = data["url"];
//       final String token = data["token"];

//       setState(() {
//         _status = "Recreating client...";
//       });

//       await _eventSubscription?.cancel();
//       await _client?.dispose();

//       await _createFreshClient();

//       setState(() {
//         _status = "Joining room...";
//       });

//       if (_client case final CallClient client) {
//         final settings = ClientSettingsUpdate.set(
//           inputs: InputSettingsUpdate.set(
//             microphone: MicrophoneInputSettingsUpdate.set(
//               isEnabled: BoolUpdate.set(true),
//             ),
//           ),
//           publishing: PublishingSettingsUpdate.set(
//             microphone: MicrophonePublishingSettingsUpdate.set(
//               isPublishing: BoolUpdate.set(true),
//             ),
//           ),
//         );

//         await _requestPermissions();

//         await client.join(
//           url: Uri.parse(roomUrl),
//           token: token,
//           clientSettings: settings,
//         );

//         await client.setInputsEnabled(microphone: true);
//       }

//       setState(() {
//         _micEnabled = true;
//       });
//     } catch (e) {
//       print(" Error: $e");
//       setState(() {
//         _connecting = false;
//         _status = "Error: $e";
//       });
//     }
//   }

//   Future<void> _leaveSession() async {
//     try {
//       await _client?.leave();
//     } catch (_) {}

//     setState(() {
//       _connected = false;
//       _micEnabled = false;
//       _status = "Disconnected";
//     });
//   }

//   Future<void> _toggleMic() async {
//     try {
//       await _client?.setInputsEnabled(microphone: !_micEnabled);
//       setState(() {
//         _micEnabled = !_micEnabled;
//       });
//     } catch (e) {
//       setState(() {
//         _status = "Mic error: $e";
//       });
//     }
//   }

//   // ── Text input ────────────────────────────────────────────────────────────

//   Future<void> _sendTextMessage(String text) async {
//     final trimmed = text.trim();
//     if (trimmed.isEmpty || _client == null || !_connected) return;

//     // Показываем сообщение пользователя в чате
//     setState(() {
//       _messages.add(ChatMessage(text: trimmed, isUser: true));
//     });
//     _scrollToBottom();

//     // Отправляем через Daily appMessage в формате RTVI
//     try {
//       final payload = jsonEncode({
//         "label": "rtvi-ai",
//         "type": "user-llm-text", // альтернатива
//         "data": {"text": trimmed},
//       });

//       print("📤 Sending: $payload");
//       await _client!.sendAppMessage(payload, null);
//     } catch (e) {
//       print("Send text error: $e");
//     }
//   }

//   void _switchToVoice() {
//     setState(() => _showTextInput = false);
//     _textController.clear();
//     FocusScope.of(context).unfocus();
//   }

//   void _switchToText() {
//     setState(() => _showTextInput = true);
//     Future.delayed(const Duration(milliseconds: 150), () {
//       _textFocus.requestFocus();
//     });
//   }

//   @override
//   void dispose() {
//     _eventSubscription?.cancel();
//     _client?.dispose();
//     _scrollController.dispose();
//     _textController.dispose();
//     _textFocus.dispose();
//     super.dispose();
//   }

//   // ─────────────── UI ──────────────────────────────────────────────────────

//   static const _bg = Color(0xFF0D0F14);
//   static const _surface = Color(0xFF161A22);
//   static const _surfaceHigh = Color(0xFF1E2430);
//   static const _accent = Color(0xFF4F8EF7);
//   static const _accentGlow = Color(0x334F8EF7);
//   static const _userBubble = Color(0xFF2563EB);
//   static const _botBubble = Color(0xFF1E2430);
//   static const _textPrimary = Color(0xFFF0F4FF);
//   static const _textSecondary = Color(0xFF8A93A8);
//   static const _danger = Color(0xFFEF4444);

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _bg,
//       // resizeToAvoidBottomInset pushes the bottom bar up when keyboard opens
//       resizeToAvoidBottomInset: true,
//       body: _clientReady ? _buildMain() : _buildLoading(),
//     );
//   }

//   Widget _buildLoading() {
//     return const Center(child: CircularProgressIndicator(color: _accent));
//   }

//   Widget _buildMain() {
//     return SafeArea(
//       child: Column(
//         children: [
//           _buildHeader(),
//           Expanded(child: _buildMessageList()),
//           _buildBottomBar(),
//         ],
//       ),
//     );
//   }

//   // ── Header ────────────────────────────────────────────────────────────────

//   Widget _buildHeader() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
//       decoration: BoxDecoration(
//         color: _surface,
//         border: Border(
//           bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
//         ),
//       ),
//       child: Row(
//         children: [
//           Stack(
//             children: [
//               Container(
//                 width: 40,
//                 height: 40,
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   gradient: const LinearGradient(
//                     colors: [Color(0xFF4F8EF7), Color(0xFF8B5CF6)],
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                   ),
//                   boxShadow: [
//                     BoxShadow(
//                       color: _accentGlow,
//                       blurRadius: 12,
//                       spreadRadius: 2,
//                     ),
//                   ],
//                 ),
//                 child: const Icon(
//                   Icons.smart_toy_rounded,
//                   color: Colors.white,
//                   size: 22,
//                 ),
//               ),
//               Positioned(
//                 right: 0,
//                 bottom: 0,
//                 child: AnimatedContainer(
//                   duration: const Duration(milliseconds: 400),
//                   width: 12,
//                   height: 12,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: _connected
//                         ? const Color(0xFF22C55E)
//                         : _textSecondary,
//                     border: Border.all(color: _surface, width: 2),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   "Voice AI",
//                   style: TextStyle(
//                     color: _textPrimary,
//                     fontSize: 16,
//                     fontWeight: FontWeight.w600,
//                     letterSpacing: 0.2,
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 AnimatedSwitcher(
//                   duration: const Duration(milliseconds: 300),
//                   child: Text(
//                     _status,
//                     key: ValueKey(_status),
//                     style: TextStyle(
//                       color: _connected
//                           ? const Color(0xFF22C55E)
//                           : _textSecondary,
//                       fontSize: 12,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           _connected
//               ? GestureDetector(
//                   onTap: _leaveSession,
//                   child: Container(
//                     height: 40,
//                     padding: const EdgeInsets.symmetric(horizontal: 16),
//                     decoration: BoxDecoration(
//                       color: _danger.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: _danger.withOpacity(0.4)),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(Icons.call_end_rounded, color: _danger, size: 18),
//                         const SizedBox(width: 6),
//                         Text(
//                           "Disconnect",
//                           style: TextStyle(
//                             color: _danger,
//                             fontSize: 13,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 )
//               : GestureDetector(
//                   onTap: _connecting ? null : _startSession,
//                   child: Container(
//                     height: 40,
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                         colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
//                       ),
//                       borderRadius: BorderRadius.circular(20),
//                       boxShadow: [
//                         BoxShadow(
//                           color: const Color(0xFF3B82F6).withOpacity(0.4),
//                           blurRadius: 12,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(
//                           Icons.power_settings_new_rounded,
//                           color: Colors.white,
//                           size: 18,
//                         ),
//                         const SizedBox(width: 8),
//                         Text(
//                           "Connect",
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 14,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//         ],
//       ),
//     );
//   }

//   // ── Messages ──────────────────────────────────────────────────────────────

//   Widget _buildMessageList() {
//     if (_messages.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(
//               Icons.forum_outlined,
//               color: _textSecondary.withOpacity(0.4),
//               size: 48,
//             ),
//             const SizedBox(height: 12),
//             Text(
//               _connected
//                   ? "Say something or type to start…"
//                   : "Connect to start talking",
//               style: TextStyle(color: _textSecondary, fontSize: 14),
//             ),
//           ],
//         ),
//       );
//     }

//     return ListView.builder(
//       controller: _scrollController,
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//       itemCount: _messages.length,
//       itemBuilder: (context, index) => _buildBubble(_messages[index]),
//     );
//   }

//   Widget _buildBubble(ChatMessage msg) {
//     return Align(
//       alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
//       child: Container(
//         margin: const EdgeInsets.symmetric(vertical: 5),
//         constraints: BoxConstraints(
//           maxWidth: MediaQuery.of(context).size.width * 0.75,
//         ),
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
//         decoration: BoxDecoration(
//           color: msg.isUser ? _userBubble : _botBubble,
//           borderRadius: BorderRadius.only(
//             topLeft: const Radius.circular(18),
//             topRight: const Radius.circular(18),
//             bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
//             bottomRight: Radius.circular(msg.isUser ? 4 : 18),
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.25),
//               blurRadius: 8,
//               offset: const Offset(0, 2),
//             ),
//           ],
//           border: msg.isUser
//               ? null
//               : Border.all(color: Colors.white.withOpacity(0.07)),
//         ),
//         child: Text(
//           msg.text,
//           style: TextStyle(color: _textPrimary, fontSize: 14.5, height: 1.5),
//         ),
//       ),
//     );
//   }

//   // ── Bottom bar ────────────────────────────────────────────────────────────

//   Widget _buildBottomBar() {
//     return Container(
//       decoration: BoxDecoration(
//         color: _surface,
//         border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06))),
//       ),
//       padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
//       child: _connecting ? _buildConnectingState() : _buildControls(),
//     );
//   }

//   Widget _buildConnectingState() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         const SizedBox(
//           width: 20,
//           height: 20,
//           child: CircularProgressIndicator(
//             strokeWidth: 2.5,
//             valueColor: AlwaysStoppedAnimation(_accent),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Text(_status, style: TextStyle(color: _textSecondary, fontSize: 14)),
//       ],
//     );
//   }

//   Widget _buildControls() {
//     return AnimatedSwitcher(
//       duration: const Duration(milliseconds: 250),
//       transitionBuilder: (child, animation) => FadeTransition(
//         opacity: animation,
//         child: SlideTransition(
//           position: Tween<Offset>(
//             begin: const Offset(0, 0.12),
//             end: Offset.zero,
//           ).animate(animation),
//           child: child,
//         ),
//       ),
//       child: _showTextInput ? _buildTextInputRow() : _buildVoiceRow(),
//     );
//   }

//   // ── Voice row ─────────────────────────────────────────────────────────────

//   Widget _buildVoiceRow() {
//     return Row(
//       key: const ValueKey('voice'),
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         // Switch to keyboard
//         GestureDetector(
//           onTap: _switchToText,
//           child: Container(
//             width: 46,
//             height: 46,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: _surfaceHigh,
//               border: Border.all(color: Colors.white.withOpacity(0.1)),
//             ),
//             child: Icon(
//               Icons.keyboard_alt_outlined,
//               color: _textSecondary,
//               size: 22,
//             ),
//           ),
//         ),
//         const SizedBox(width: 24),
//         // Mic with pulse
//         Stack(
//           alignment: Alignment.center,
//           children: [
//             GestureDetector(
//               onTap: _connected ? _toggleMic : null,
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 250),
//                 width: 64,
//                 height: 64,
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: _micEnabled ? _accent : _surfaceHigh,
//                   boxShadow: _micEnabled
//                       ? [
//                           BoxShadow(
//                             color: _accentGlow,
//                             blurRadius: 20,
//                             spreadRadius: 4,
//                           ),
//                         ]
//                       : [],
//                   border: Border.all(
//                     color: _micEnabled
//                         ? _accent
//                         : Colors.white.withOpacity(0.12),
//                     width: 1.5,
//                   ),
//                 ),
//                 child: Icon(
//                   _micEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
//                   color: _micEnabled ? Colors.white : _textSecondary,
//                   size: 28,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ── Text input row ────────────────────────────────────────────────────────

//   Widget _buildTextInputRow() {
//     return Row(
//       key: const ValueKey('text'),
//       crossAxisAlignment: CrossAxisAlignment.end,
//       children: [
//         // Back to voice
//         GestureDetector(
//           onTap: _switchToVoice,
//           child: Container(
//             width: 46,
//             height: 46,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: _surfaceHigh,
//               border: Border.all(color: Colors.white.withOpacity(0.1)),
//             ),
//             child: Icon(Icons.mic_rounded, color: _textSecondary, size: 22),
//           ),
//         ),
//         const SizedBox(width: 10),
//         // Input + send
//         Expanded(
//           child: Container(
//             constraints: const BoxConstraints(maxHeight: 130),
//             decoration: BoxDecoration(
//               color: _surfaceHigh,
//               borderRadius: BorderRadius.circular(22),
//               border: Border.all(color: Colors.white.withOpacity(0.1)),
//             ),
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.end,
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _textController,
//                     focusNode: _textFocus,
//                     style: TextStyle(color: _textPrimary, fontSize: 14.5),
//                     maxLines: null,
//                     keyboardType: TextInputType.multiline,
//                     textInputAction: TextInputAction.newline,
//                     decoration: InputDecoration(
//                       hintText: "Type a message…",
//                       hintStyle: TextStyle(
//                         color: _textSecondary,
//                         fontSize: 14.5,
//                       ),
//                       contentPadding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
//                       border: InputBorder.none,
//                     ),
//                   ),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.only(right: 6, bottom: 6),
//                   child: GestureDetector(
//                     onTap: () => _sendTextMessage(_textController.text),
//                     child: Container(
//                       width: 36,
//                       height: 36,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         gradient: const LinearGradient(
//                           colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                         ),
//                         boxShadow: [
//                           BoxShadow(
//                             color: _accentGlow,
//                             blurRadius: 10,
//                             spreadRadius: 1,
//                           ),
//                         ],
//                       ),
//                       child: const Icon(
//                         Icons.arrow_upward_rounded,
//                         color: Colors.white,
//                         size: 18,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }

// // ─────────────────────────────────────────────
// // Pulse animation painter (ripple rings on mic)
// // ─────────────────────────────────────────────
// class _PulsePainter extends CustomPainter {
//   final double progress;
//   final Color color;
//   _PulsePainter({required this.progress, required this.color})
//     : super(repaint: null);

//   @override
//   void paint(Canvas canvas, Size size) {
//     final center = Offset(size.width / 2, size.height / 2);
//     for (int i = 0; i < 3; i++) {
//       final delay = i / 3.0;
//       final p = ((progress + delay) % 1.0);
//       final radius = size.width * 0.5 * p * 1.6;
//       final opacity = (1 - p) * 0.5;
//       final paint = Paint()
//         ..color = color.withOpacity(opacity)
//         ..style = PaintingStyle.stroke
//         ..strokeWidth = 2;
//       canvas.drawCircle(center, radius, paint);
//     }
//   }

//   @override
//   bool shouldRepaint(_PulsePainter old) => old.progress != progress;
// }

// class _PulseRings extends StatefulWidget {
//   final bool active;
//   final Color color;
//   const _PulseRings({required this.active, required this.color});

//   @override
//   State<_PulseRings> createState() => _PulseRingsState();
// }

// class _PulseRingsState extends State<_PulseRings>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;

//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1600),
//     )..repeat();
//   }

//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (!widget.active) return const SizedBox(width: 88, height: 88);
//     return AnimatedBuilder(
//       animation: _ctrl,
//       builder: (_, __) => CustomPaint(
//         size: const Size(88, 88),
//         painter: _PulsePainter(progress: _ctrl.value, color: widget.color),
//       ),
//     );
//   }
// }
