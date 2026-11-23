import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_config.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';

// [UI]: Kunci navigator global untuk deep link navigasi dari handler notifikasi
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // [FUNGSI]: Inisialisasi database lokal Hive & buka box penyimpanan
  await Hive.initFlutter();
  await Hive.openBox(AppConfig.favoriteRacesBox);
  await Hive.openBox(AppConfig.localDataBox);

  // [FUNGSI]: Inisialisasi koneksi client database online Supabase PostgreSQL
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );

  // [FUNGSI]: Inisialisasi service notifikasi lokal Android
  await NotificationService.init(navKey: navigatorKey);

  runApp(McLarenHubApp(navigatorKey: navigatorKey));
}

class McLarenHubApp extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  const McLarenHubApp({super.key, required this.navigatorKey});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'McLaren F1 Fan Hub', // <-- Judul aplikasi
      debugShowCheckedModeBanner: false, // <-- Ubah ke true untuk memunculkan banner DEBUG
      navigatorKey: navigatorKey,
      // [UI]: Pengaturan tema global aplikasi (Dark mode, warna primer papaya orange, dan card dark)
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppConfig.anthraciteDark,
        primaryColor: AppConfig.papayaOrange, // <-- Warna primer tema aplikasi
        colorScheme: const ColorScheme.dark(
          primary: AppConfig.papayaOrange,
          secondary: AppConfig.papayaOrange,
          surface: AppConfig.cardDark,
        ),
        // [UI]: Styling global snackbar melayang (Floating dengan border radius 10)
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10), // <-- Kelengkungan rounded SnackBar
          ),
        ),
        useMaterial3: true,
        // [UI]: Styling global AppBar (Tanpa bayangan elevasi scroll dan warna transparan)
        appBarTheme: const AppBarTheme(
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      // [UI]: Halaman awal yang pertama kali dimuat saat aplikasi dibuka
      home: const SplashScreen(), // <-- Rute halaman pertama aplikasi
    );
  }
}
