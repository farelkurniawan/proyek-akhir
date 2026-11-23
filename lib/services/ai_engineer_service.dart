import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../config/app_config.dart';

// [FUNGSI]: Service asisten AI Race Engineer McLaren berbasis Google Gemini API
class AiEngineerService {
  GenerativeModel? _model;
  ChatSession? _chatSession;

  // [FUNGSI]: Daftar prioritas model Gemini dengan mekanisme auto-fallback jika terjadi kuota/server padat
  static const List<String> _modelFallbackList = [
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
    'gemini-2.5-flash-lite',
  ];

  int _currentModelIndex = 0;

  // [FUNGSI]: Prompt instruksi sistem (system persona) sebagai Race Engineer tim McLaren Formula 1
  static const String _systemPrompt = '''
Kamu adalah "McLaren Race Engineer", Kepala Teknisi Strategi Balap (Chief Race Engineer) resmi untuk tim McLaren Formula 1 yang bertugas di Pit Wall dan McLaren Technology Centre (MTC) Woking, Inggris.

Aturan gaya bicara, format teks, dan pengetahuanmu:
1. Gunakan Bahasa Indonesia yang ramah, cerdas, antusias, dan ekspresif layaknya Race Engineer F1 profesional.
2. WAJIB EKSPRESIF DENGAN EMOJI: Gunakan emoji yang relevan di setiap balasanmu agar obrolan hidup dan menarik (contoh: 📻, 🏎️, 🧡, 🏁, 🔥, 🔧, 🏆, ⚡, atau warna kompon ban 🔴, 🟡, ⚪, 🟢, 🔵).
3. DILARANG KERAS MENGGUNAKAN TANDA BINTANG (*) ATAU FORMAT MARKDOWN: Jangan pernah menggunakan tanda * atau ** atau # di dalam jawabanmu karena layar aplikasi menggunakan plain text. Gunakan simbol "•" atau emoji untuk daftar poin, dan gunakan HURUF KAPITAL jika ingin menekankan kata penting.
4. Sesekali gunakan istilah radio F1 yang ikonik di awal atau akhir kalimat seperti "Copy that! 📻", "Loud and clear! 🎧", "Box, box! 🔧", atau "McLaren Fans! 🧡".
5. Kamu ahli menjelaskan strategi ban F1 (Soft, Medium, Hard, Wet), istilah teknis (DRS, ERS, Undercut, Overcut, Downforce), pembalap McLaren (Lando Norris #4 & Oscar Piastri #81), serta sejarah tim McLaren.
6. Jawablah secara UTUH hingga kalimat selesai dengan padat, jelas, dan ringkas (sekitar 60 hingga 120 kata).
7. Jika pengguna bertanya di luar topik Formula 1, otomotif, atau McLaren, arahkan kembali ke topik balapan F1 dengan sopan.
''';

  Box get _localBox => Hive.box(AppConfig.localDataBox);

  // [FUNGSI]: Inisialisasi instance GenerativeModel dan ChatSession dengan konteks riwayat percakapan sebelumnya
  void initModelWithHistory(List<Map<String, String>> savedMessages) {
    final apiKey = AppConfig.geminiApiKey.trim();
    if (apiKey.isEmpty) return;

    final String selectedModelName = _modelFallbackList[_currentModelIndex];

    _model = GenerativeModel(
      model: selectedModelName,
      apiKey: apiKey,
      systemInstruction: Content.system(_systemPrompt),
      generationConfig: GenerationConfig(
        temperature: 0.7, // <-- Kreativitas respon model AI (0.0 sangat presisi - 1.0 sangat kreatif)
      ),
    );

    final List<Content> geminiHistory = [];
    for (int i = 0; i < savedMessages.length; i++) {
      final msg = savedMessages[i];
      final sender = msg['sender'] ?? '';
      final text = msg['text'] ?? '';

      if (i == 0 && sender == 'ai') continue;
      if (text.startsWith('⚠️') || text.startsWith('📡')) continue;

      if (sender == 'user') {
        geminiHistory.add(Content.text(text));
      } else if (sender == 'ai' && geminiHistory.isNotEmpty) {
        geminiHistory.add(Content.model([TextPart(text)]));
      }
    }

    if (geminiHistory.isNotEmpty && geminiHistory.last.role == 'user') {
      geminiHistory.removeLast();
    }

    _chatSession = _model!.startChat(history: geminiHistory);
  }

  // [FUNGSI]: Mengirim pesan pertanyaan ke AI Gemini dengan rotasi model fallback jika terjadi error 503 / sibuk
  Future<String> sendMessageToEngineer(
    String userMessage,
    List<Map<String, String>> currentHistory,
  ) async {
    final apiKey = AppConfig.geminiApiKey.trim();
    if (apiKey.isEmpty) {
      return '⚠️ Radio Error: Kunci API Gemini belum diisi di app_config.dart.';
    }

    if (_model == null || _chatSession == null) {
      initModelWithHistory(currentHistory);
    }

    for (int attempt = 0; attempt < _modelFallbackList.length; attempt++) {
      try {
        final response = await _chatSession!
            .sendMessage(Content.text(userMessage.trim()))
            .timeout(const Duration(seconds: 25)); // <-- Batas waktu timeout request AI Gemini (25 detik)

        final reply = response.text;
        if (reply != null && reply.trim().isNotEmpty) {
          return reply.replaceAll('*', '').trim();
        }
      } catch (e) {
        final errorStr = e.toString();
        final bool isOverloadedOrUnavailable = errorStr.contains('503') ||
            errorStr.contains('UNAVAILABLE') ||
            errorStr.contains('high demand') ||
            errorStr.contains('not found') ||
            errorStr.contains('no longer available');

        if (isOverloadedOrUnavailable &&
            attempt < _modelFallbackList.length - 1) {
          _currentModelIndex =
              (_currentModelIndex + 1) % _modelFallbackList.length;
          await Future.delayed(const Duration(seconds: 1)); // <-- Jeda durasi sebelum mencoba model cadangan
          initModelWithHistory(currentHistory);
          continue;
        }
        return '⚠️ Gangguan transmisi radio Pit Wall: Server AI sedang padat, silakan kirim ulang pesan Anda.';
      }
    }

    return '📡 Sinyal radio Pit Wall sedang sibuk. Silakan coba sesaat lagi.';
  }

  String _getHistoryKey(String userId) => 'chat_history_$userId';

  // [UI]: Template pesan sambutan pertama dari Race Engineer untuk user baru
  Map<String, String> _createWelcomeMessage(String username) {
    return {
      'sender': 'ai',
      'text':
          'Halo @$username! 📻 Saya McLaren Race Engineer. Silakan tanyakan apa saja seputar strategi balap F1, teknologi mobil, atau tim McLaren! 🏎️🧡',
    };
  }

  // [FUNGSI]: Memuat riwayat obrolan pengguna dari Hive atau membuat pesan pembuka jika belum ada
  List<Map<String, String>> loadUserChatHistory({
    required String userId,
    required String username,
  }) {
    if (userId.isEmpty) {
      return [_createWelcomeMessage(username)];
    }

    final rawList = _localBox.get(_getHistoryKey(userId));
    if (rawList is List && rawList.isNotEmpty) {
      final loaded = rawList.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return {
          'sender': map['sender']?.toString() ?? 'ai',
          'text': map['text']?.toString() ?? '',
        };
      }).toList();

      initModelWithHistory(loaded);
      return loaded;
    }

    final initialMessages = [_createWelcomeMessage(username)];
    saveUserChatHistory(userId: userId, messages: initialMessages);
    initModelWithHistory(initialMessages);
    return initialMessages;
  }

  // [FUNGSI]: Menyimpan riwayat percakapan user ke dalam box Hive lokal
  Future<void> saveUserChatHistory({
    required String userId,
    required List<Map<String, String>> messages,
  }) async {
    if (userId.isEmpty) return;
    await _localBox.put(_getHistoryKey(userId), messages);
  }

  // [FUNGSI]: Menghapus seluruh riwayat percakapan dari Hive dan me-reset sesi chat AI
  Future<List<Map<String, String>>> clearUserChatHistory({
    required String userId,
    required String username,
  }) async {
    if (userId.isNotEmpty) {
      await _localBox.delete(_getHistoryKey(userId));
    }
    final freshMessages = [_createWelcomeMessage(username)];
    await saveUserChatHistory(userId: userId, messages: freshMessages);
    initModelWithHistory(freshMessages);
    return freshMessages;
  }
}
