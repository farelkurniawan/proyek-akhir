import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Memulai timer transisi otomatis saat splash screen pertama dimuat
    _navigateToNext();
  }

  // [FUNGSI]: Menunggu durasi delay 2 detik lalu berpindah halaman ke OnboardingScreen
  Future<void> _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 2)); // <-- Ubah durasi jeda splash screen di sini

    if (!mounted) return;

    // [UI]: Navigasi perpindahan rute ke OnboardingScreen dengan penggantian riwayat (pushReplacement)
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Tampilan splash screen dengan latar belakang putih bersih
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // [UI]: Logo aset resmi McLaren (Tinggi 90 dengan fallback icon)
            Image.asset(
              'assets/mclaren.png',
              height: 90, // <-- Ukuran tinggi logo di sini
              errorBuilder: (_, _, _) => const Icon(
                Icons.sports_motorsports, 
                color: AppConfig.papayaOrange,
                size: 90,
              ),
            ),
            const SizedBox(height: 40),
            // [UI]: Indikator loading melingkar (Warna papaya orange dan stroke width 3)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: AppConfig.papayaOrange, // <-- Warna loading indicator
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
