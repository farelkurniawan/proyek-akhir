import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import 'auth/login_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      body: Stack(
        children: [
          // [UI]: Foto background layar penuh pembalap McLaren (Lando & Oscar)
          Positioned.fill(
            child: Image.asset(
              'assets/landoscar.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppConfig.anthraciteDark,
                child: const Center(
                  child: Text(
                    'Gambar tidak ditemukan',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),

          // [UI]: Lapisan gradient hitam agar teks judul dan deskripsi terbaca jelas
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.5),
                    Colors.black.withValues(alpha: 0.95),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),

          // [UI]: Konten teks sambutan dan tombol navigasi di bagian bawah layar
          Positioned(
            left: 24,
            right: 24,
            bottom: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // [UI]: Teks judul utama onboarding (Ukuran font 28, weightBlack, warna putih)
                const Text(
                  'Selamat Datang di\nMcLaren Fan Hub App',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28, // <-- Ukuran font judul utama onboarding
                    fontWeight: AppConfig.weightBlack,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                // [UI]: Teks deskripsi aplikasi (Ukuran font 14, warna white70)
                const Text(
                  'Aplikasi pendamping F1 Anda. Didedikasikan untuk penggemar McLaren. Dapatkan info terbaru, statistik, dan lainnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),
                // [UI]: Tombol 'Mulai Sekarang' (Warna papaya orange, tinggi 55, radius 12)
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    // [FUNGSI]: Navigasi perpindahan rute ke halaman LoginScreen
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConfig.papayaOrange, // <-- Warna utama tombol mulai
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12), // <-- Kelengkungan sudut tombol
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Mulai Sekarang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: AppConfig.weightBold,
                      ),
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
}
