import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../services/ai_engineer_service.dart';
import '../../services/auth_service.dart';
import '../race_hub/widgets/tire_prediction_widget.dart';

class PitWallScreen extends StatefulWidget {
  const PitWallScreen({super.key});

  @override
  State<PitWallScreen> createState() => _PitWallScreenState();
}

class _PitWallScreenState extends State<PitWallScreen> {
  // [FUNGSI]: Inisialisasi service AI Gemini Engineer dan autentikasi user
  final AiEngineerService _aiService = AiEngineerService();
  final AuthService _authService = AuthService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _userId = '';
  String _username = 'Driver';
  bool _isAiTyping = false;
  bool _isLoadingHistory = true;

  List<Map<String, String>> _messages = [];

  // [FUNGSI]: Daftar saran pertanyaan cepat seputar strategi balap McLaren & F1
  final List<String> _quickPrompts = [
    'Bedanya ban Soft, Medium, & Hard?',
    'Siapa pembalap McLaren saat ini?',
    'Apa itu Undercut vs Overcut?',
    'Bagaimana cara kerja DRS?',
    'Sejarah singkat McLaren F1',
  ];

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Memuat session user aktif dan riwayat chat tersimpan di Hive
    _loadUserSessionAndHistory();
  }

  // [FUNGSI]: Ambil identitas user dan riwayat percakapan dari local storage Hive
  Future<void> _loadUserSessionAndHistory() async {
    final user = await _authService.getCurrentUser();
    final uid = user['user_id'] ?? '';
    final uname = user['username']?.isNotEmpty == true
        ? user['username']!
        : 'Driver';

    final savedHistory = _aiService.loadUserChatHistory(
      userId: uid,
      username: uname,
    );

    if (!mounted) return;
    setState(() {
      _userId = uid;
      _username = uname;
      _messages = savedHistory;
      _isLoadingHistory = false;
    });

    _scrollToBottom();
  }

  // [FUNGSI]: Kirim pesan user ke API Gemini AI dan simpan respon ke Hive
  Future<void> _sendMessage(String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || _isAiTyping) return;

    _messageController.clear();

    setState(() {
      _messages.add({
        'sender': 'user',
        'text': cleanText,
      });
      _isAiTyping = true;
    });

    _scrollToBottom();

    try {
      await _aiService.saveUserChatHistory(
        userId: _userId,
        messages: _messages,
      );

      // [FUNGSI]: Pemanggilan API AI Gemini dengan konteks riwayat percakapan
      final aiReply = await _aiService.sendMessageToEngineer(
        cleanText,
        _messages,
      );

      if (!mounted) return;

      setState(() {
        _messages.add({
          'sender': 'ai',
          'text': aiReply,
        });
      });

      await _aiService.saveUserChatHistory(
        userId: _userId,
        messages: _messages,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'sender': 'ai',
          'text':
              '⚠️ Transmisi radio gagal terhubung. Periksa koneksi internet Anda dan coba lagi.',
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAiTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  // [UI]: Dialog konfirmasi untuk menghapus seluruh riwayat chat lokal
  Future<void> _showDeleteHistoryConfirmationDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppConfig.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
        ),
        title: const Text(
          'Hapus Riwayat Chat?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: AppConfig.weightBold,
            color: AppConfig.blackText,
          ),
        ),
        content: const Text(
          'Seluruh percakapan Anda dengan Race Engineer akan dihapus.',
          style: TextStyle(
            fontSize: 13,
            color: AppConfig.greyText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: AppConfig.greyText,
                fontWeight: AppConfig.weightSemiBold,
              ),
            ),
          ),
          // [FUNGSI]: Reset riwayat percakapan di Hive box dan update state UI
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConfig.error,
              foregroundColor: AppConfig.pureWhite,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final resetMessages = await _aiService.clearUserChatHistory(
                userId: _userId,
                username: _username,
              );
              if (!mounted) return;
              setState(() {
                _messages = resetMessages;
              });
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: const Text('Riwayat chat berhasil dihapus'),
                    backgroundColor: AppConfig.success,
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    margin: const EdgeInsets.all(16),
                  ),
                );
            },
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: AppConfig.weightBold),
            ),
          ),
        ],
      ),
    );
  }

  // [FUNGSI]: Auto-scroll ke pesan percakapan paling bawah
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

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Background putih layar Pit Wall AI
    return Container(
      color: AppConfig.pureWhite,
      child: Column(
        children: [
          // [UI]: Header bar Pit Wall dengan ikon headset dan tombol hapus riwayat
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppConfig.pureWhite,
              border: Border(
                bottom: BorderSide(color: AppConfig.lightGrey),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppConfig.lightOrange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.headset_mic_outlined,
                    color: AppConfig.papayaOrange, // <-- Warna aksen ikon headset
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'McLaren Race Engineer',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: AppConfig.weightBold,
                          color: AppConfig.blackText,
                        ),
                      ),
                      Text(
                        'Asisten Strategi F1 & McLaren',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppConfig.greyText,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        _isAiTyping ? AppConfig.greyText : AppConfig.error,
                    disabledForegroundColor: AppConfig.greyText,
                    side: BorderSide(
                      color: _isAiTyping
                          ? AppConfig.borderGrey
                          : AppConfig.error.withValues(alpha: 0.4),
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusSmall),
                    ),
                  ),
                  onPressed:
                      _isAiTyping ? null : _showDeleteHistoryConfirmationDialog,
                  icon: const Icon(Icons.delete_outline, size: 15),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: AppConfig.weightSemiBold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // [UI]: Baris horizontal filter cepat (quick prompts) & widget prediksi ban AI
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _quickPrompts.length + 1, 
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const TirePredictionWidget();
                }

                final prompt = _quickPrompts[index - 1];
                return ActionChip(
                  backgroundColor: AppConfig.offWhite,
                  disabledColor: AppConfig.lightGrey,
                  side: BorderSide(
                    color: _isAiTyping
                        ? AppConfig.borderGrey.withValues(alpha: 0.5)
                        : AppConfig.borderGrey,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  ),
                  label: Text(
                    prompt,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: _isAiTyping
                          ? AppConfig.greyText
                          : AppConfig.blackText,
                      fontWeight: AppConfig.weightSemiBold,
                    ),
                  ),
                  onPressed: _isAiTyping ? null : () => _sendMessage(prompt),
                );
              },
            ),
          ),

          // [UI]: Daftar gelembung chat percakapan (user vs AI)
          Expanded(
            child: _isLoadingHistory
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppConfig.papayaOrange,
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: _messages.length + (_isAiTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length && _isAiTyping) {
                        return _buildTypingIndicator();
                      }

                      final msg = _messages[index];
                      final isUser = msg['sender'] == 'user';

                      // [UI]: Bubble chat (oranye untuk user, abu terang untuk AI)
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78, // <-- Lebar maksimal balon chat (78% lebar layar)
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? AppConfig.papayaOrange // <-- Warna bubble chat pengguna
                                : AppConfig.offWhite,
                            borderRadius: BorderRadius.only(
                              topLeft:
                                  const Radius.circular(AppConfig.radiusLarge),
                              topRight:
                                  const Radius.circular(AppConfig.radiusLarge),
                              bottomLeft: Radius.circular(
                                isUser ? AppConfig.radiusLarge : 4,
                              ),
                              bottomRight: Radius.circular(
                                isUser ? 4 : AppConfig.radiusLarge,
                              ),
                            ),
                            border: isUser
                                ? null
                                : Border.all(color: AppConfig.borderGrey),
                          ),
                          child: SelectableText(
                            msg['text'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: isUser
                                  ? AppConfig.pureWhite
                                  : AppConfig.blackText,
                              fontWeight: isUser
                                  ? AppConfig.weightSemiBold
                                  : AppConfig.weightRegular,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // [UI]: Area textfield input pesan chat & tombol kirim
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: const BoxDecoration(
              color: AppConfig.pureWhite,
              border: Border(top: BorderSide(color: AppConfig.borderGrey)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppConfig.blackText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tanya seputar F1 atau McLaren...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppConfig.greyText,
                      ),
                      filled: true,
                      fillColor: AppConfig.offWhite,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24), // <-- Kelengkungan rounded bar input chat
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // [UI]: Tombol kirim pesan melingkar dengan ikon send
                SizedBox(
                  width: 42,
                  height: 42,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConfig.papayaOrange, // <-- Warna utama tombol kirim pesan
                      disabledBackgroundColor: AppConfig.lightGrey,
                      foregroundColor: AppConfig.pureWhite,
                      disabledForegroundColor: AppConfig.greyText,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    onPressed: _isAiTyping
                        ? null
                        : () => _sendMessage(_messageController.text),
                    child: Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: _isAiTyping
                          ? AppConfig.greyText
                          : AppConfig.pureWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Indikator animasi loading saat AI sedang merespons (mengetik)
  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppConfig.offWhite,
          borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
          border: Border.all(color: AppConfig.borderGrey),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppConfig.papayaOrange, // <-- Warna loading indikator mengetik
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Mengetik...',
              style: TextStyle(
                fontSize: 12,
                color: AppConfig.greyText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
