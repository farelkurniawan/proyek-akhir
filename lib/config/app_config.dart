import 'package:flutter/material.dart';

class AppConfig {
  // [FUNGSI]: URL endpoint database cloud Supabase PostgreSQL
  static const String supabaseUrl = 'https://nnegknvtxeuehkgzkiwa.supabase.co'; // <-- Endpoint URL Supabase
  // [FUNGSI]: Anon API Key untuk otentikasi client ke Supabase
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5uZWdrbnZ0eGV1ZWhrZ3praXdhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE5OTQyNDcsImV4cCI6MjEwNzU3MDI0N30.T3D4ueqgAO-8u7rfv1PgZ2yM6ZNXV8wOuIeeGgkoWb8';
  // [FUNGSI]: API Key untuk layanan AI Google Gemini
  static const String geminiApiKey = 'AQ.Ab8RN6KHEZe4E6N0A_pbjI0wUy5Ca6pSQ12QaB21UCTnr3uTwA'; // <-- API Key Google Gemini AI

  // [FUNGSI]: Endpoint publik API Ergast F1 untuk data balapan musim berjalan
  static const String ergastF1ApiUrl = 'https://api.jolpi.ca/ergast/f1/current.json'; // <-- URL API data balapan F1
  // [FUNGSI]: Endpoint publik API Frankfurter untuk konversi kurs mata uang real-time
  static const String currencyApiUrl = 'https://api.frankfurter.app/latest?from=GBP&to=IDR,USD,EUR'; // <-- URL API kurs mata uang

  // [FUNGSI]: Titik koordinat GPS markas McLaren Technology Centre (MTC) di Woking, Inggris
  static const double mtcLatitude = 51.345833; // <-- Titik garis lintang (latitude) MTC
  static const double mtcLongitude = -0.548333; // <-- Titik garis bujur (longitude) MTC

  // [FUNGSI]: Nama box penyimpanan lokal database Hive
  static const String favoriteRacesBox = 'favorite_races_box'; // <-- Nama box Hive balapan favorit
  static const String localDataBox = 'app_local_data_box'; // <-- Nama box Hive data umum aplikasi

  // [UI]: Warna identitas utama tim McLaren F1 (Papaya Orange, Anthracite Dark, Card Dark)
  static const Color papayaOrange = Color(0xFFFF8000); // <-- Warna primer utama tim McLaren
  static const Color anthraciteDark = Color(0xFF141416); // <-- Warna tema gelap utama
  static const Color cardDark = Color(0xFF1F1F23);

  // [UI]: Variasi warna papaya untuk aksen gradient dan hover
  static const Color papayaBright = Color(0xFFFFA040);
  static const Color papayaDark = Color(0xFFCC6600);

  // [UI]: Warna latar belakang dan permukaan elevated mode gelap
  static const Color background = Color(0xFF0A0A0A);
  static const Color surfaceElevated = Color(0xFF1F1F23);
  static const Color divider = Color(0xFF2A2A2E);

  // [UI]: Warna tipografi teks (Primary putih, Secondary abu terang, Tertiary abu redup)
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8B8B8);
  static const Color textTertiary = Color(0xFF7A7A7A);

  // [UI]: Warna indikator status (Hijau berhasil dan Merah gagal/batal)
  static const Color success = Color(0xFF00C853); // <-- Warna status sukses
  static const Color error = Color(0xFFE53935); // <-- Warna status error/gagal

  // [UI]: Warna nuansa terang/putih untuk kartu konten dan teks gelap
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF5F5F5);
  static const Color lightGrey = Color(0xFFEEEEEE);
  static const Color borderGrey = Color(0xFFE0E0E0);
  static const Color blackText = Color(0xFF0A0A0A);
  static const Color greyText = Color(0xFF666666);
  static const Color lightOrange = Color(0xFFFFF3E0);

  // [UI]: Konstanta ukuran radius sudut kartu dan tombol (Small 8, Medium 12, Large 16)
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;

  // [UI]: Konstanta ketebalan font teks (Black w900, Bold w700, SemiBold w600, Regular w400)
  static const FontWeight weightBlack = FontWeight.w900;
  static const FontWeight weightBold = FontWeight.w700;
  static const FontWeight weightSemiBold = FontWeight.w600;
  static const FontWeight weightRegular = FontWeight.w400;
}
