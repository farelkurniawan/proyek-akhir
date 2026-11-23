import 'package:intl/intl.dart';

// [FUNGSI]: Utilitas konversi waktu UTC balapan ke format tanggal dan jam lokal berdasarkan offset
class TimeConverter {
  // [FUNGSI]: Mem-parsing tanggal ISO dan menambahkan offset jam untuk diformat ke format hari, tanggal, jam
  static String convert({
    required String date,
    required String utcTime,
    required int offsetHours,
  }) {
    try {
      final cleanTime = utcTime.replaceAll('Z', '');
      final dt = DateTime.parse('${date}T$cleanTime').toUtc();
      final converted = dt.add(Duration(hours: offsetHours)); // <-- Penyesuaian waktu berdasarkan selisih jam zona waktu
      return DateFormat('EEE, dd MMM yyyy • HH:mm').format(converted); // <-- Pola susunan format tanggal dan jam balapan
    } catch (_) {
      return '$date • $utcTime'; // <-- Teks fallback jika format tanggal/jam tidak valid
    }
  }
}
