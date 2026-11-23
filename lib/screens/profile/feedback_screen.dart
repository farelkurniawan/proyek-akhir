import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../../config/app_config.dart';
import '../../services/auth_service.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // [FUNGSI]: Controller text input pesan kesan & saran serta service autentikasi
  final TextEditingController _feedbackCtrl = TextEditingController();
  final AuthService _auth = AuthService();
  late Box _box;

  List<String> _feedbacks = [];
  String _userId = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _box = Hive.box(AppConfig.localDataBox);
    // [FUNGSI]: Mengambil identitas user dan memuat data feedback yang tersimpan di Hive
    _initUserAndFeedbacks();
  }

  // [FUNGSI]: Memuat daftar feedback kesan & pesan dari Hive box lokal pengguna
  Future<void> _initUserAndFeedbacks() async {
    final user = await _auth.getCurrentUser();
    final uid = user['user_id'] ?? '';
    if (mounted) {
      setState(() {
        _userId = uid;
        _feedbacks = List<String>.from(_box.get('pam_feedbacks_$uid', defaultValue: <String>[]));
        _isLoading = false;
      });
    }
  }

  // [FUNGSI]: Menyimpan entri kesan & saran baru ke Hive box lokal pengguna
  void _saveFeedback() async {
    final text = _feedbackCtrl.text.trim();
    if (text.isEmpty || _userId.isEmpty) return;

    setState(() { _feedbacks.insert(0, text); });
    await _box.put('pam_feedbacks_$_userId', _feedbacks);

    _feedbackCtrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Scaffold layar Kesan & Saran dengan latar putih bersih
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      appBar: AppBar(
        backgroundColor: AppConfig.pureWhite,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppConfig.blackText),
        title: const Text('Kesan & Saran PAM', style: TextStyle(color: AppConfig.blackText, fontWeight: AppConfig.weightBlack)),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppConfig.papayaOrange))
        : Column(
        children: [
          // [UI]: Baris input field teks saran & tombol kirim oranye papaya
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _feedbackCtrl,
                    style: const TextStyle(color: AppConfig.blackText, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Tulis kesan & saran...',
                      hintStyle: const TextStyle(color: AppConfig.greyText, fontSize: 13),
                      filled: true,
                      fillColor: AppConfig.offWhite,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConfig.radiusMedium), borderSide: const BorderSide(color: AppConfig.borderGrey)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConfig.radiusMedium), borderSide: const BorderSide(color: AppConfig.borderGrey)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppConfig.radiusMedium), borderSide: const BorderSide(color: AppConfig.papayaOrange, width: 1.5)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // [UI]: Tombol kirim pesan dengan ikon send melengkung
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(color: AppConfig.papayaOrange, borderRadius: BorderRadius.circular(AppConfig.radiusMedium)), // <-- Warna dan radius tombol kirim saran
                  child: IconButton(
                    onPressed: _saveFeedback, 
                    icon: const Icon(Icons.send_rounded, color: AppConfig.pureWhite, size: 20),
                  ),
                ),
              ],
            ),
          ),
          // [UI]: ListView daftar kartu ulasan kesan & saran yang tersimpan
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _feedbacks.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppConfig.pureWhite, 
                    borderRadius: BorderRadius.circular(AppConfig.radiusMedium), // <-- Radius sudut kartu ulasan saran
                    border: Border.all(color: AppConfig.borderGrey),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(_feedbacks[index], style: const TextStyle(color: AppConfig.blackText, fontSize: 14, height: 1.4)),
                    // [FUNGSI]: Menghapus item feedback dari Hive box dan update state UI
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppConfig.error),
                      onPressed: () async {
                        setState(() { _feedbacks.removeAt(index); });
                        await _box.put('pam_feedbacks_$_userId', _feedbacks);
                      },
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
