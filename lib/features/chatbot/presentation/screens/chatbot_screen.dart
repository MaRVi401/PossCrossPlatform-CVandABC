import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import '../../../../app/di/injection.dart';
import '../../../../shared/widgets/main_drawer.dart';
import '../stores/chatbot_store.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final ChatbotStore _store = sl<ChatbotStore>();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend() {
    final text = _inputController.text;
    if (text.trim().isEmpty) return;

    _inputController.clear();
    _store.sendMessage(text).then((_) => _scrollToBottom());
  }

  /// Gaya Markdown untuk balasan AI, disamakan dengan tampilan di website:
  /// header tabel tebal, border tipis abu-abu, teks tabel lebih kecil, list rapi.
  MarkdownStyleSheet _markdownStyle(BuildContext context) {
    const slate800 = Color(0xFF1E293B);
    const slate700 = Color(0xFF334155);
    const slate900 = Color(0xFF0F172A);
    const slate200 = Color(0xFFE2E8F0);
    const slate50 = Color(0xFFF8FAFC);

    return MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.5),
      strong: const TextStyle(
        color: slate900,
        fontWeight: FontWeight.w600,
      ),
      listBullet: const TextStyle(color: Colors.black87, fontSize: 14),
      listIndent: 18,
      blockSpacing: 8,
      code: const TextStyle(
        backgroundColor: Color(0xFFF1F5F9),
        color: slate800,
        fontSize: 12.5,
      ),
      // Tabel
      tableHead: const TextStyle(
        color: slate800,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      tableBody: const TextStyle(color: slate700, fontSize: 12.5),
      tableHeadAlign: TextAlign.left,
      tableBorder: TableBorder.all(color: slate200, width: 1),
      tableCellsPadding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      tableCellsDecoration: const BoxDecoration(color: slate50),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryIndigo = Color(0xFF1E1B4B);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.smart_toy_rounded, color: Colors.amber),
            SizedBox(width: 8),
            // Flexible + ellipsis supaya judul tidak overflow di layar sempit
            Flexible(
              child: Text(
                'AI Operational Assistant',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        backgroundColor: primaryIndigo,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus Chat',
            onPressed: () => _store.clearChat(),
          ),
        ],
      ),
      drawer: const MainDrawer(currentRoute: 'chatbot'),
      body: Column(
        children: [
          // Banner Info Chatbot
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: primaryIndigo,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Tanyakan stok produk real-time atau ringkasan laporan penjualan.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ),

          // Area Bubble Chat
          Expanded(
            child: Observer(
              builder: (_) {
                if (_store.messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada percakapan.\nCoba ketik "Berapa stok Kopi?" atau "Total penjualan hari ini"',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _store.messages.length,
                  itemBuilder: (context, index) {
                    final msg = _store.messages[index];
                    final isUser = msg.role == 'user';

                    return Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(
                          // Balasan AI diberi ruang lebih lebar agar tabel muat
                          maxWidth: MediaQuery.of(context).size.width *
                              (isUser ? 0.8 : 0.92),
                        ),
                        decoration: BoxDecoration(
                          color: isUser ? primaryIndigo : Colors.white,
                          border: isUser
                              ? null
                              : Border.all(color: const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(14),
                            topRight: const Radius.circular(14),
                            bottomLeft: Radius.circular(isUser ? 14 : 2),
                            bottomRight: Radius.circular(isUser ? 2 : 14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(10),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: isUser
                            // Pesan pengguna: teks biasa
                            ? Text(
                                msg.content,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              )
                            // Balasan AI: render Markdown (tabel, tebal, list)
                            : MarkdownBody(
                                data: msg.content,
                                styleSheet: _markdownStyle(context),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Indicator Loading & Error
          Observer(
            builder: (_) {
              if (_store.isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text('AI sedang mengetik...',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                );
              }
              if (_store.errorMessage != null) {
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    _store.errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // Input Form Box
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            // SafeArea di dalam Container: latar putih tetap menutup area
            // di bawah tombol navigasi sistem Android.
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        decoration: InputDecoration(
                          hintText: 'Tanyakan sesuatu ke AI...',
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide:
                                const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                        ),
                        onSubmitted: (_) => _handleSend(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.send_rounded, color: primaryIndigo),
                      onPressed: _handleSend,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}