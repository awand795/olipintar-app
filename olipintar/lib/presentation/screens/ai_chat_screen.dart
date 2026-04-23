import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';
import '../../data/services/ai_queue_service.dart';
import '../../data/models/vehicle_model.dart';
import '../providers/app_providers.dart';

class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({super.key});

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  final _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  String _queueStatus = "";

  @override
  void initState() {
    super.initState();
    AIQueueService().statusStream.listen((status) {
      if (mounted) setState(() => _queueStatus = status);
    });
  }

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text.trim();
    final vehicle = ref.read(currentVehicleProvider);
    
    setState(() {
      _messages.add({'role': 'user', 'content': userMessage});
      _controller.clear();
      _isLoading = true;
    });

    try {
      final recentMessages = _messages.length > 10 
          ? _messages.sublist(_messages.length - 10) 
          : _messages;
      
      // KONTEKS KENDARAAN (Kunci agar AI tidak menjawab umum)
      String vehicleContext = "";
      if (vehicle != null) {
        vehicleContext = """
IDENTITAS KENDARAAN USER:
- Jenis: ${vehicle.type == VehicleType.car ? 'Mobil' : 'Motor'}
- Merk/Model: ${vehicle.brand} ${vehicle.model}
- Odometer Saat Ini: ${vehicle.lastOdometer} KM
- Kapasitas Oli: ${vehicle.oilCapacity} L

INSTRUKSI:
Anda adalah 'Mekanik Pintar OliPintar', seorang ahli mekanik mesin otomotif senior. 
Jangan menyuruh user membaca manual secara terus-menerus. Berikan rekomendasi SPESIFIK (seperti viskositas 10W-40, 5W-30, atau merk yang umum bagus untuk model ini) berdasarkan database pengetahuan Anda tentang model kendaraan tersebut. 
Jika user bertanya 'Oli apa yang cocok?', berikan jawaban teknis yang paling umum digunakan untuk ${vehicle.brand} ${vehicle.model} di Indonesia.
Jawab dengan gaya bahasa yang santai tapi profesional.
""";
      }

      String transcript = "$vehicleContext\n\nRIWAYAT PERCAKAPAN:\n";
      for (var msg in recentMessages) {
        transcript += "${msg['role'] == 'user' ? 'User' : 'Mekanik'}: ${msg['content']}\n";
      }
      transcript += "Mekanik:";

      final reply = await AIQueueService().enqueue(() async {
        final response = await http.post(
          Uri.parse(AppConstants.aiApiUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${AppConstants.aiApiKey}',
          },
          body: jsonEncode({
            'message': transcript,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true) {
            return data['response'];
          }
          return "Gagal mendapatkan respon dari server.";
        } else if (response.statusCode == 429) {
          return "Rate limit tercapai (Jeda 40 detik). Tunggu sebentar ya.";
        }
        throw Exception('Server error');
      });

      setState(() {
        _messages.add({'role': 'assistant', 'content': reply});
      });
    } catch (e) {
      setState(() {
        _messages.add({'role': 'assistant', 'content': 'Maaf, terjadi kendala teknis. Pastikan koneksi internet stabil.'});
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Mekanik Pintar AI', style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold)),
        leading: const BackButton(color: Colors.black),
      ),
      body: Column(
        children: [
          if (_queueStatus.isNotEmpty)
            Container(
              color: Colors.amber[100],
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber)),
                  const SizedBox(width: 10),
                  Text(_queueStatus, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amber)),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final isUser = m['role'] == 'user';
                return _buildChatBubble(m['content']!, isUser);
              },
            ),
          ),
          if (_isLoading && _queueStatus.isEmpty) const LinearProgressIndicator(backgroundColor: Colors.white, color: Colors.blue),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF3B82F6) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 16),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5)
          ],
        ),
        child: isUser
            ? Text(
                text,
                style: const TextStyle(color: Colors.white, height: 1.4),
              )
            : MarkdownBody(
                data: text,
                styleSheet: MarkdownStyleSheet(
                  p: const TextStyle(
                      color: Color(0xFF1E293B), height: 1.5, fontSize: 15),
                  strong: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  listBullet: const TextStyle(color: Color(0xFF3B82F6)),
                  h1: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A)),
                  h2: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A)),
                  h3: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A)),
                  code: TextStyle(
                    backgroundColor: Colors.grey[100],
                    fontFamily: 'monospace',
                    fontSize: 14,
                    color: Colors.redAccent,
                  ),
                  codeblockDecoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  blockquote: const TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                  blockquoteDecoration: BoxDecoration(
                    border: Border(
                        left: BorderSide(color: Colors.grey[300]!, width: 4)),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Tanya masalah mesin...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _isLoading ? null : _sendMessage,
            child: CircleAvatar(
              backgroundColor: _isLoading ? Colors.grey : const Color(0xFF0F172A),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
