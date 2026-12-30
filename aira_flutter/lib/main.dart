import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;

void main() => runApp(const AiraApp());

class AiraApp extends StatelessWidget {
  const AiraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Aira',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF080B14),
      colorScheme: const ColorScheme.dark(primary: Color(0xFF8B7CFF), secondary: Color(0xFF53D9D1)),
      useMaterial3: true,
    ),
    home: const AiraHome(),
  );
}

class ChatMessage {
  ChatMessage(this.text, this.fromUser);
  final String text;
  final bool fromUser;
}

class AiraHome extends StatefulWidget {
  const AiraHome({super.key});
  @override
  State<AiraHome> createState() => _AiraHomeState();
}

class _AiraHomeState extends State<AiraHome> {
  static const apiBaseUrl = String.fromEnvironment('AI_API_BASE_URL');
  final controller = TextEditingController();
  final speech = stt.SpeechToText();
  final tts = FlutterTts();
  final messages = <ChatMessage>[
    ChatMessage('Hello! Main Aira hoon. Aaj main aapki kya help kar sakti hoon?', false),
  ];
  bool listening = false;
  bool sending = false;
  bool speakReplies = true;
  String status = 'Ready when you are';

  @override
  void initState() {
    super.initState();
    tts.setLanguage('hi-IN');
    tts.setSpeechRate(0.46);
  }

  @override
  void dispose() {
    controller.dispose();
    tts.stop();
    speech.stop();
    super.dispose();
  }

  Future<void> toggleListening() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() { listening = false; status = 'Ready when you are'; });
      return;
    }
    final available = await speech.initialize(
      onStatus: (value) { if (mounted) setState(() { listening = value == 'listening'; status = listening ? 'Listening…' : 'Ready when you are'; }); },
      onError: (error) { if (mounted) setState(() { listening = false; status = 'Mic unavailable: ${error.errorMsg}'; }); },
    );
    if (!available) {
      if (mounted) setState(() => status = 'Speech recognition is not available on this device.');
      return;
    }
    if (mounted) setState(() { listening = true; status = 'Listening…'; });
    await speech.listen(
      localeId: 'hi_IN',
      listenFor: const Duration(seconds: 45),
      pauseFor: const Duration(seconds: 4),
      onResult: (result) {
        if (!mounted) return;
        setState(() => controller.text = result.recognizedWords);
        if (result.finalResult) {
          setState(() { listening = false; status = 'Voice captured'; });
          sendMessage();
        }
      },
    );
  }

  Future<void> sendMessage() async {
    final prompt = controller.text.trim();
    if (prompt.isEmpty || sending) return;
    setState(() {
      messages.add(ChatMessage(prompt, true));
      controller.clear();
      sending = true;
      status = 'Aira is thinking…';
    });
    try {
      if (apiBaseUrl.isEmpty) {
        throw Exception('AI service is not connected yet. Configure AI_API_BASE_URL to enable live replies.');
      }
      final response = await http.post(
        Uri.parse('${apiBaseUrl.replaceAll(RegExp(r'/$'), '')}/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': messages.map((m) => {'role': m.fromUser ? 'user' : 'assistant', 'content': m.text}).toList(),
        }),
      ).timeout(const Duration(seconds: 45));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('AI service returned ${response.statusCode}.');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final reply = (data['reply'] ?? data['message'] ?? '').toString().trim();
      if (reply.isEmpty) throw Exception('AI service returned an empty reply.');
      if (!mounted) return;
      setState(() => messages.add(ChatMessage(reply, false)));
      if (speakReplies) await tts.speak(reply);
      if (mounted) setState(() => status = 'Ready when you are');
    } catch (error) {
      if (!mounted) return;
      final explanation = error.toString().replaceFirst('Exception: ', '');
      setState(() {
        messages.add(ChatMessage(explanation, false));
        status = 'Service setup needed';
      });
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: const Color(0xFF0D1220),
      title: const Row(children: [
        Icon(Icons.auto_awesome, color: Color(0xFF9D8DFF)),
        SizedBox(width: 10),
        Text('AIRA', style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w800)),
      ]),
      actions: [
        IconButton(
          tooltip: speakReplies ? 'Turn voice replies off' : 'Turn voice replies on',
          onPressed: () => setState(() => speakReplies = !speakReplies),
          icon: Icon(speakReplies ? Icons.volume_up_rounded : Icons.volume_off_rounded),
        ),
      ],
    ),
    body: Column(children: [
      const SizedBox(height: 18),
      Container(
        width: 112, height: 112,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xFF5C4DC2), Color(0xFF171D3C), Color(0xFF0B1020)]),
          boxShadow: [BoxShadow(color: const Color(0xFF8373FF).withValues(alpha: 0.28), blurRadius: 34, spreadRadius: 4)],
          border: Border.all(color: const Color(0xFF8D80FF).withValues(alpha: 0.55)),
        ),
        child: const Icon(Icons.graphic_eq_rounded, size: 48, color: Color(0xFFE4E0FF)),
      ),
      const SizedBox(height: 10),
      Text(status, style: const TextStyle(color: Color(0xFF9AA4BD), fontSize: 12)),
      const SizedBox(height: 14),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return Align(
              alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 310),
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                decoration: BoxDecoration(
                  color: message.fromUser ? const Color(0xFF5145A8) : const Color(0xFF151C2D),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                ),
                child: Text(message.text, style: const TextStyle(height: 1.4, fontSize: 14)),
              ),
            );
          },
        ),
      ),
      if (sending) const LinearProgressIndicator(minHeight: 2),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(children: [
            IconButton.filledTonal(
              onPressed: sending ? null : toggleListening,
              icon: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded),
              style: IconButton.styleFrom(backgroundColor: listening ? const Color(0xFF9B4059) : const Color(0xFF222844)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Message Aira…',
                  filled: true,
                  fillColor: const Color(0xFF151C2D),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: sending ? null : sendMessage,
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
          ]),
        ),
      ),
    ]),
  );
}
